import 'package:flutter/material.dart';

/// Tokens del diseño (ver canvas "WalkingApp Diseño").
class AppColors {
  static const bg = Color(0xFFF4FBF7);
  static const ink = Color(0xFF12332B);
  static const muted = Color(0xFF4A6A60);
  static const primary = Color(0xFF0B7F59);
  static const ring = Color(0xFF19B27A);
  static const mint = Color(0xFFDDF5EA);
  static const teal = Color(0xFF12A5B5);
  static const sun = Color(0xFFFFB547);
  static const coral = Color(0xFFF2674A);
}

/// Colores del tema Atardecer (premio "sunset"): fondo y acentos cálidos.
// ponytail: solo cambian el fondo, los botones y la barra inferior; el resto de los
// colores (anillos, barras) son constantes del diseño y siguen verdes.
class SunsetColors {
  static const bg = Color(0xFFFFF4E8);
  static const accent = Color(0xFFD9573A);
  static const soft = Color(0xFFFFE3CC);
}

ThemeData buildTheme({bool sunset = false}) => ThemeData(
  useMaterial3: true,
  fontFamily: 'Nunito',
  colorScheme: ColorScheme.fromSeed(
    seedColor: sunset ? SunsetColors.accent : AppColors.primary,
  ),
  scaffoldBackgroundColor: sunset ? SunsetColors.bg : AppColors.bg,
  // fontFamily también aquí: el textTheme base trae Roboto y pisaría el de arriba.
  textTheme: ThemeData.light().textTheme.apply(
    fontFamily: 'Nunito',
    bodyColor: AppColors.ink,
    displayColor: AppColors.ink,
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.white,
    indicatorColor: sunset ? SunsetColors.soft : AppColors.mint,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      shape: const StadiumBorder(),
      // fontFamily aquí también: el estilo de un botón reemplaza al del tema y sin
      // ella se vería con la letra por defecto del sistema en vez de Nunito.
      textStyle: const TextStyle(
        fontFamily: 'Nunito',
        fontSize: 18,
        fontWeight: FontWeight.w900,
      ),
    ),
  ),
);
