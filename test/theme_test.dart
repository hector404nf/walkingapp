import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/core/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la fuente Nunito está declarada y se puede cargar', () async {
    final data = await rootBundle.load('assets/fonts/Nunito-Variable.ttf');
    expect(data.lengthInBytes, greaterThan(100000));
  });

  test('el tema usa Nunito en todos los estilos de texto', () {
    final t = buildTheme().textTheme;
    expect(t.bodyMedium?.fontFamily, 'Nunito');
    expect(t.titleLarge?.fontFamily, 'Nunito');
    expect(t.labelLarge?.fontFamily, 'Nunito');
  });

  test('Atardecer cambia fondo y barra; sin el premio todo sigue verde', () {
    final base = buildTheme();
    final sunset = buildTheme(sunset: true);
    expect(base.scaffoldBackgroundColor, AppColors.bg);
    expect(sunset.scaffoldBackgroundColor, SunsetColors.bg);
    expect(base.navigationBarTheme.indicatorColor, AppColors.mint);
    expect(sunset.navigationBarTheme.indicatorColor, SunsetColors.soft);
    expect(sunset.colorScheme.primary, isNot(base.colorScheme.primary));
  });
}
