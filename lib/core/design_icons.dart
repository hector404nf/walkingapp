import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Íconos e ilustraciones del diseño (canvas "WalkingApp Diseño"), con los mismos
/// trazos del SVG original para que se vean idénticos.
const _stroke =
    'fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"';

String _icon(String body, {double width = 2.2}) =>
    '<svg viewBox="0 0 24 24" $_stroke stroke-width="$width">$body</svg>';

final iconHome = _icon(
  '<path d="M3 11l9-8 9 8v10a1 1 0 0 1-1 1h-5v-6h-6v6H4a1 1 0 0 1-1-1z"/>',
);
final iconMap = _icon(
  '<path d="M9 3L3 5v16l6-2 6 2 6-2V3l-6 2-6-2zM9 3v16M15 5v16"/>',
);
final iconTarget = _icon(
  '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1"/>',
);
final iconTrophy = _icon(
  '<path d="M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0zM7 6H4v1a3 3 0 0 0 3 3M17 6h3v1a3 3 0 0 1-3 3"/>',
);
final iconPerson = _icon(
  '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
);
final iconBack = _icon('<path d="M15 5l-7 7 7 7"/>', width: 2.6);
final iconChevron = _icon('<path d="M9 5l7 7-7 7"/>', width: 2.6);
final iconLocate = _icon(
  '<circle cx="12" cy="12" r="4"/><path d="M12 2v4M12 18v4M2 12h4M18 12h4"/>',
  width: 2.4,
);

const iconFlame =
    '<svg viewBox="0 0 24 24"><path d="M12 2c1 4 6 6 6 12a6 6 0 0 1-12 0c0-3 2-4 2-7 2 1 3 2 4 4 1-3 0-6 0-9z" fill="#F2674A"/></svg>';
const iconCoin =
    '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="10" fill="#FFB547"/><circle cx="12" cy="12" r="6" fill="none" stroke="#7A4B00" stroke-width="2"/></svg>';
const iconPlay =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M8 5v14l11-7z" fill="#fff"/></svg>';
const iconPause =
    '<svg viewBox="0 0 24 24"><rect x="6" y="5" width="4" height="14" rx="1.5" fill="#fff"/><rect x="14" y="5" width="4" height="14" rx="1.5" fill="#fff"/></svg>';
const iconStop =
    '<svg viewBox="0 0 24 24"><rect x="6" y="6" width="12" height="12" rx="3" fill="#B8341A"/></svg>';

/// Medalla del diseño: círculo [top] con cinta [ribbon].
String medalSvg(String top, String ribbon) =>
    '<svg viewBox="0 0 24 24"><circle cx="12" cy="10" r="7" fill="$top"/><path d="M8 16l-2 6 6-3 6 3-2-6" fill="$ribbon"/></svg>';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Dibuja un SVG del diseño. En los de trazo, `currentColor` toma [color].
class Svg extends StatelessWidget {
  const Svg(this.markup, {super.key, this.size = 22, this.color});
  final String markup;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    color == null ? markup : markup.replaceAll('currentColor', _hex(color!)),
    width: size,
    height: size,
  );
}
