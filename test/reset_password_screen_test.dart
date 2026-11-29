import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/features/auth/reset_password_screen.dart';

void main() {
  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: ResetPasswordScreen()));
  }

  testWidgets('al inicio solo pide el correo', (t) async {
    await open(t);
    expect(find.text('Recupera tu contraseña'), findsOneWidget);
    expect(find.text('Enviar código'), findsOneWidget);
    // El código y la contraseña nueva aparecen recién cuando el código se envió.
    expect(find.text('Código de 6 dígitos'), findsNothing);
    expect(find.text('Contraseña nueva'), findsNothing);
  });

  testWidgets('sin correo válido no envía nada y lo dice', (t) async {
    await open(t);
    await t.tap(find.text('Enviar código'));
    await t.pump();
    expect(find.text('Escribe tu correo'), findsOneWidget);
    // sigue en el primer paso: no apareció el campo del código
    expect(find.text('Código de 6 dígitos'), findsNothing);

    await t.enterText(find.byType(TextField).first, 'esto-no-es-un-correo');
    await t.tap(find.text('Enviar código'));
    await t.pump();
    expect(find.text('Escribe tu correo'), findsOneWidget);
  });
}
