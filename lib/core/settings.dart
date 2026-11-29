import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Cómo te habla Pipo. Se elige en Perfil; "agresivo" es solo humor, tú decides.
enum PipoTone { kind, spicy, savage }

const toneNames = {
  PipoTone.kind: 'Amable',
  PipoTone.spicy: 'Picante',
  PipoTone.savage: 'Agresivo',
};

/// Ajustes de la app guardados en el teléfono (no van a la cuenta).
class Settings {
  const Settings({
    this.tone = PipoTone.kind,
    this.remind = false,
    this.remindHour = 18,
    this.dark = false,
  });
  final PipoTone tone;
  final bool remind, dark;
  final int remindHour;

  Settings copyWith({
    PipoTone? tone,
    bool? remind,
    int? remindHour,
    bool? dark,
  }) => Settings(
    tone: tone ?? this.tone,
    remind: remind ?? this.remind,
    remindHour: remindHour ?? this.remindHour,
    dark: dark ?? this.dark,
  );
}

class SettingsController extends Notifier<Settings> {
  static const _store = FlutterSecureStorage();

  @override
  Settings build() {
    Future.microtask(_load);
    return const Settings();
  }

  Future<void> _load() async {
    try {
      final tone = await _store.read(key: 'set_tone');
      final hour = int.tryParse(await _store.read(key: 'set_hour') ?? '');
      state = Settings(
        tone: PipoTone.values.firstWhere(
          (t) => t.name == tone,
          orElse: () => PipoTone.kind,
        ),
        remind: await _store.read(key: 'set_remind') == '1',
        remindHour: hour != null && hour >= 0 && hour < 24 ? hour : 18,
        dark: await _store.read(key: 'set_dark') == '1',
      );
    } catch (_) {
      // sin almacenamiento (pruebas, web): se queda con los valores por defecto
    }
  }

  Future<void> _put(String key, String value) async {
    try {
      await _store.write(key: key, value: value);
    } catch (_) {}
  }

  void setTone(PipoTone t) {
    state = state.copyWith(tone: t);
    _put('set_tone', t.name);
  }

  void setRemind(bool v) {
    state = state.copyWith(remind: v);
    _put('set_remind', v ? '1' : '0');
  }

  void setHour(int h) {
    state = state.copyWith(remindHour: h);
    _put('set_hour', '$h');
  }

  void setDark(bool v) {
    state = state.copyWith(dark: v);
    _put('set_dark', v ? '1' : '0');
  }
}

final settingsProvider = NotifierProvider<SettingsController, Settings>(
  SettingsController.new,
);
