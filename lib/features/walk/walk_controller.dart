import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'walk_session.dart';

class WalkState {
  const WalkState({
    this.running = false,
    this.paused = false,
    this.elapsed = Duration.zero,
    this.distanceM = 0,
    this.points = const [],
    this.error,
    this.startedAt,
    this.endedAt,
    this.here,
  });

  /// Última ubicación recibida, aunque no cuente para la ruta (poca precisión o
  /// quieto). El mapa la usa para seguir a la persona.
  final TrackPoint? here;
  final bool running, paused;
  final Duration elapsed;
  final double distanceM;
  final List<TrackPoint> points;
  final String? error;
  final DateTime? startedAt, endedAt;

  WalkState copyWith({
    bool? running,
    bool? paused,
    Duration? elapsed,
    double? distanceM,
    List<TrackPoint>? points,
    String? error,
    DateTime? endedAt,
    TrackPoint? here,
  }) => WalkState(
    running: running ?? this.running,
    paused: paused ?? this.paused,
    elapsed: elapsed ?? this.elapsed,
    distanceM: distanceM ?? this.distanceM,
    points: points ?? this.points,
    error: error ?? this.error,
    startedAt: startedAt,
    endedAt: endedAt ?? this.endedAt,
    here: here ?? this.here,
  );
}

class WalkController extends Notifier<WalkState> {
  WalkSession _session = WalkSession();
  StreamSubscription<Position>? _sub;
  Timer? _timer;

  @override
  WalkState build() {
    ref.onDispose(_cancel);
    return const WalkState();
  }

  Future<void> start() async {
    if (state.running) return;
    final problem = await _permissionProblem();
    if (problem != null) {
      state = WalkState(error: problem);
      return;
    }
    _session = WalkSession();
    state = WalkState(running: true, startedAt: DateTime.now());
    unawaited(_seedPosition());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.paused) {
        state = state.copyWith(
          elapsed: state.elapsed + const Duration(seconds: 1),
        );
      }
    });
    _sub = Geolocator.getPositionStream(locationSettings: _settings()).listen(
      _onPosition,
      onError: (_) => state = state.copyWith(error: 'No pudimos leer el GPS'),
    );
  }

  /// En Android la grabación corre como servicio en primer plano (con una
  /// notificación fija): así sigue con la pantalla apagada o la app en segundo plano.
  LocationSettings _settings() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Grabando tu caminata',
          notificationText: 'WalkingApp está registrando tu ruta',
          notificationChannelName: 'Grabación de caminata',
          // Ícono propio y simple: el adaptable de la app no sirve en la barra de estado.
          notificationIcon: AndroidResource(name: 'ic_stat_walk'),
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 5,
    );
  }

  /// Ubica a la persona una sola vez, para centrar el mapa sin estar grabando.
  Future<void> locateOnce() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final p =
          await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              timeLimit: Duration(seconds: 10),
            ),
          );
      state = state.copyWith(
        here: TrackPoint(
          p.latitude,
          p.longitude,
          p.timestamp,
          accuracy: p.accuracy,
        ),
      );
    } catch (_) {
      // sin ubicación el mapa se queda en el centro por defecto
    }
  }

  void pause() => state = state.copyWith(paused: true);
  void resume() => state = state.copyWith(paused: false);

  /// Termina la caminata y devuelve el resumen final.
  WalkState stop() {
    _cancel();
    state = state.copyWith(
      running: false,
      paused: false,
      endedAt: DateTime.now(),
    );
    return state;
  }

  /// Ubicación conocida al instante para centrar el mapa mientras el GPS se afina.
  Future<void> _seedPosition() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      // Si ya llegó una lectura del stream, esa es más reciente.
      if (p != null && state.running && state.here == null) {
        state = state.copyWith(
          here: TrackPoint(
            p.latitude,
            p.longitude,
            p.timestamp,
            accuracy: p.accuracy,
          ),
        );
      }
    } catch (_) {
      // sin última ubicación (p. ej. web): el stream traerá la primera
    }
  }

  void _onPosition(Position p) {
    // El mapa sigue a la persona con cada lectura, cuente o no para la ruta.
    state = state.copyWith(
      here: TrackPoint(
        p.latitude,
        p.longitude,
        p.timestamp,
        accuracy: p.accuracy,
      ),
    );
    if (state.paused) return;
    final accepted = _session.add(
      TrackPoint(p.latitude, p.longitude, p.timestamp, accuracy: p.accuracy),
    );
    if (accepted) {
      state = state.copyWith(
        distanceM: _session.distanceM,
        points: List.of(_session.points),
      );
    }
  }

  void _cancel() {
    _sub?.cancel();
    _timer?.cancel();
    _sub = null;
    _timer = null;
  }

  Future<String?> _permissionProblem() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'Activa la ubicación (GPS) para registrar tu ruta';
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return 'Necesitamos permiso de ubicación para registrar tu ruta';
    }
    return null;
  }
}

final walkProvider = NotifierProvider<WalkController, WalkState>(
  WalkController.new,
);
