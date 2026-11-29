import 'package:flutter/painting.dart';

/// Modo oscuro: invierte la luminosidad y gira el tono 180° para que el verde siga
/// siendo verde y el coral coral (el "invertir inteligente" de los navegadores).
/// Sale `0.9 * (255 - H·c) + 14`, con H la rotación de tono: el blanco queda casi
/// negro (#0E) y no negro puro.
/// ponytail: no es una paleta oscura diseñada; los colores se ven aproximados y el
/// mapa de Google queda claro. Si te gusta el modo oscuro, pasar los colores fijos a
/// tokens de tema y dibujar una paleta propia.
const darkFilter = ColorFilter.matrix(<double>[
  0.5166, -1.287, -0.1296, 0, 243.5, //
  -0.3834, -0.387, -0.1296, 0, 243.5, //
  -0.3834, -1.287, 0.7704, 0, 243.5, //
  0, 0, 0, 1, 0, //
]);
