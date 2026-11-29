/// 7420 -> "7.420" (separador de miles estilo es-PY).
String fmtInt(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

String _two(int n) => n.toString().padLeft(2, '0');

/// 3240 m -> "3,24 km"
String fmtKm(num meters, {int decimals = 2}) =>
    '${(meters / 1000).toStringAsFixed(decimals).replaceAll('.', ',')} km';

const _weekdays = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// "miércoles"
String weekdayName(DateTime d) => _weekdays[d.weekday - 1];

/// "sábado" -> "Sábado"
String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "Sábado 11"
String dayLabel(DateTime d) => '${cap(weekdayName(d))} ${d.day}';

/// "mañana", "tarde" o "noche" según la hora.
String dayPart(DateTime d) => d.hour < 12
    ? 'mañana'
    : d.hour < 19
    ? 'tarde'
    : 'noche';

/// "18:05"
String fmtHm(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// Duración corta: "47 min" o "1h 02m".
String fmtMinutes(Duration d) => d.inMinutes < 60
    ? '${d.inMinutes} min'
    : '${d.inHours}h ${_two(d.inMinutes % 60)}m';

/// Reloj corto de resumen: "47:10" (o "1:02:05" si pasa la hora).
String fmtShortClock(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  return h > 0 ? '$h:${_two(m)}:${_two(s)}' : '${_two(m)}:${_two(s)}';
}
