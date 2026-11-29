import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/features/rewards/rewards_screen.dart';

/// Regresión: el diálogo de canje cerraba la pantalla en vez del diálogo
/// (dejaba la app en blanco) cuando la pantalla vive en un Navigator anidado,
/// como pasa dentro de la barra inferior.
void main() {
  Future<void> open(WidgetTester t, void Function(bool?) onResult) async {
    await t.pumpWidget(
      MaterialApp(
        home: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async =>
                      onResult(await confirmRedeem(context, 'Gorro', 300)),
                  child: const Text('Pantalla de premios'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Pantalla de premios'));
    await t.pumpAndSettle();
    expect(find.text('¿Canjear "Gorro"?'), findsOneWidget);
  }

  testWidgets('canjear cierra solo el diálogo y la pantalla sigue ahí', (
    t,
  ) async {
    bool? result;
    await open(t, (r) => result = r);
    await t.tap(find.text('Canjear'));
    await t.pumpAndSettle();
    expect(result, isTrue);
    expect(find.text('¿Canjear "Gorro"?'), findsNothing);
    expect(
      find.text('Pantalla de premios'),
      findsOneWidget,
    ); // no quedó en blanco
  });

  testWidgets('"Ahora no" tampoco cierra la pantalla', (t) async {
    bool? result;
    await open(t, (r) => result = r);
    await t.tap(find.text('Ahora no'));
    await t.pumpAndSettle();
    expect(result, isFalse);
    expect(find.text('Pantalla de premios'), findsOneWidget);
  });
}
