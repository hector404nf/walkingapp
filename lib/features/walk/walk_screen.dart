import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/design_icons.dart';
import '../../core/format.dart';
import '../../core/map_style.dart';
import '../../core/pipo_voice.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../profile/profile_repository.dart';
import '../steps/steps_controller.dart';
import 'walk_controller.dart';
import 'walk_session.dart';

// ponytail: centro por defecto mientras llega la primera ubicación (Asunción).
const _fallback = LatLng(-25.2637, -57.5759);
// ponytail: pasos estimados por distancia (0,75 m/paso); reemplazar por el contador real (health/pedometer).
const _stepM = 0.75;

/// Caminata en vivo (tablero "3 · Caminata en vivo" del diseño). Se abre sin grabar;
/// la grabación empieza con el botón de play (o con "Empezar caminata" de Inicio).
class WalkScreen extends ConsumerStatefulWidget {
  const WalkScreen({super.key});

  @override
  ConsumerState<WalkScreen> createState() => _WalkScreenState();
}

class _WalkScreenState extends ConsumerState<WalkScreen> {
  GoogleMapController? _map;

  @override
  void initState() {
    super.initState();
    // Aunque no se esté grabando, se ubica a la persona para centrar el mapa.
    Future.microtask(() {
      if (!ref.read(walkProvider).running) {
        ref.read(walkProvider.notifier).locateOnce();
      }
    });
  }

  @override
  void dispose() {
    _map?.dispose();
    super.dispose();
  }

  void _finish() {
    ref.read(walkProvider.notifier).stop();
    context.go('/summary');
  }

  /// Volver no corta la grabación: sigue en segundo plano y se retoma desde "Mapa".
  void _back() => context.canPop() ? context.pop() : context.go('/home');

  void _center() {
    final h = ref.read(walkProvider).here;
    if (h != null) {
      _map?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(h.lat, h.lng), 17));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(walkProvider);
    // Sin grabar (o con una caminata ya terminada) los números se ven en cero.
    final live = s.running ? s : WalkState(here: s.here, error: s.error);
    final ctl = ref.read(walkProvider.notifier);
    ref.listen<TrackPoint?>(walkProvider.select((w) => w.here), (_, here) {
      if (here != null) {
        _map?.animateCamera(CameraUpdate.newLatLng(LatLng(here.lat, here.lng)));
      }
    });
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: const Color(0xFFE9F3E4),
      body: Stack(
        children: [
          Positioned.fill(
            child: _LiveMap(
              state: live,
              onCreated: (c) {
                _map = c;
                // Si la ubicación llegó antes que el mapa, centrarlo ya.
                final h = ref.read(walkProvider).here;
                if (h != null) {
                  c.moveCamera(
                    CameraUpdate.newLatLngZoom(LatLng(h.lat, h.lng), 17),
                  );
                }
              },
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: top + 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Round(
                  tooltip: 'Volver',
                  onTap: _back,
                  child: Svg(iconBack, size: 22, color: AppColors.ink),
                ),
                _StatusPill(live, s.running, s.paused),
              ],
            ),
          ),
          Positioned(
            right: 16,
            top: top + 96,
            child: _Round(
              tooltip: 'Centrar en mi posición',
              onTap: _center,
              child: Svg(iconLocate, size: 22, color: AppColors.ink),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _Sheet(
              state: live,
              running: s.running,
              paused: s.paused,
              onPlay: ctl.start,
              onPause: ctl.pause,
              onResume: ctl.resume,
              onStop: _finish,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveMap extends StatelessWidget {
  const _LiveMap({required this.state, required this.onCreated});
  final WalkState state;
  final ValueChanged<GoogleMapController> onCreated;

  @override
  Widget build(BuildContext context) {
    // ponytail: el mapa de Google en web necesita otra clave; se prueba en dispositivo.
    if (kIsWeb) {
      return const ColoredBox(
        color: Color(0xFFE9F3E4),
        child: Center(
          child: Text(
            'El mapa se ve en el teléfono',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.muted,
            ),
          ),
        ),
      );
    }
    final line = [for (final p in state.points) LatLng(p.lat, p.lng)];
    final here = state.here;
    return GoogleMap(
      style: mapStyleJson,
      initialCameraPosition: CameraPosition(
        target: line.isNotEmpty
            ? line.last
            : here != null
            ? LatLng(here.lat, here.lng)
            : _fallback,
        zoom: 17,
      ),
      onMapCreated: onCreated,
      polylines: {
        // Borde blanco por debajo y la línea coral por encima, como en el diseño.
        Polyline(
          polylineId: const PolylineId('casing'),
          points: line,
          color: Colors.white,
          width: 13,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        ),
        Polyline(
          polylineId: const PolylineId('route'),
          points: line,
          color: AppColors.coral,
          width: 7,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        ),
      },
      markers: {
        if (line.isNotEmpty)
          Marker(
            markerId: const MarkerId('start'),
            position: line.first,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
          ),
      },
      // El punto azul de "mi ubicación" solo si ya se sabe dónde está la persona.
      myLocationEnabled: here != null && state.error == null,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
    );
  }
}

/// Botón redondo blanco de 44 px con sombra (volver, centrar).
class _Round extends StatelessWidget {
  const _Round({
    required this.child,
    required this.onTap,
    required this.tooltip,
  });
  final Widget child;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tooltip,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(dimension: 44, child: Center(child: child)),
        ),
      ),
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.s, this.running, this.paused);
  final WalkState s;
  final bool running, paused;

  @override
  Widget build(BuildContext context) {
    final good = s.here != null && s.here!.accuracy <= WalkSession.maxAccuracyM;
    final (label, color) = s.error != null
        ? ('Sin GPS', AppColors.coral)
        : !running
        ? ('Listo para empezar', const Color(0xFF9DBDB0))
        : paused
        ? ('En pausa', AppColors.sun)
        : good
        ? ('Grabando · GPS bueno', AppColors.ring)
        : ('Grabando · buscando GPS', AppColors.sun);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _Sheet extends ConsumerWidget {
  const _Sheet({
    required this.state,
    required this.running,
    required this.paused,
    required this.onPlay,
    required this.onPause,
    required this.onResume,
    required this.onStop,
  });
  final WalkState state;
  final bool running, paused;
  final VoidCallback onPlay, onPause, onResume, onStop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = state;
    final steps = (s.distanceM / _stepM).round();
    final goal = ref.watch(profileProvider).value?.dailyGoal ?? 10000;
    final left = goal - ref.watch(stepsProvider).today;
    final tone = ref.watch(settingsProvider.select((x) => x.tone));
    final mood = !running
        ? PipoMood.ready
        : left > 0
        ? PipoMood.behind
        : PipoMood.done;
    final message = s.error != null
        ? null
        : 'Pipo dice: ${pipoLine(tone, mood, left: left)}';
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .12),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFD5E7DD),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  fmtClock(s.elapsed),
                  style: const TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    letterSpacing: -1,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Tiempo en movimiento',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _Tile(
                    (s.distanceM / 1000)
                        .toStringAsFixed(2)
                        .replaceAll('.', ','),
                    'km',
                  ),
                  const SizedBox(width: 8),
                  _Tile(fmtPace(s.elapsed, s.distanceM), 'min / km'),
                  const SizedBox(width: 8),
                  _Tile(fmtInt(steps), 'pasos'),
                ],
              ),
              const SizedBox(height: 14),
              if (s.error != null)
                _Note(
                  s.error!,
                  const Color(0xFFFFE6DF),
                  const Color(0xFF6B1F0E),
                )
              else
                _Note(
                  message!,
                  const Color(0xFFFFF1D6),
                  const Color(0xFF7A4B00),
                ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Big(
                    tooltip: !running
                        ? 'Empezar'
                        : paused
                        ? 'Reanudar'
                        : 'Pausar',
                    color: AppColors.primary,
                    shadow: AppColors.primary.withValues(alpha: .35),
                    onTap: !running ? onPlay : (paused ? onResume : onPause),
                    child: Svg(
                      running && !paused ? iconPause : iconPlay,
                      size: 30,
                    ),
                  ),
                  if (running) ...[
                    const SizedBox(width: 22),
                    _Big(
                      tooltip: 'Terminar caminata',
                      color: const Color(0xFFFFE6DF),
                      onTap: onStop,
                      child: const Svg(iconStop, size: 28),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón grande y redondo de 76 px (pausa/play y terminar).
class _Big extends StatelessWidget {
  const _Big({
    required this.child,
    required this.color,
    required this.onTap,
    required this.tooltip,
    this.shadow,
  });
  final Widget child;
  final Color color;
  final Color? shadow;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tooltip,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: shadow == null
            ? null
            : [
                BoxShadow(
                  color: shadow!,
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(dimension: 76, child: Center(child: child)),
        ),
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text, this.bg, this.fg);
  final String text;
  final Color bg, fg;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg),
    ),
  );
}
