import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/features/profile/delete_account_dialog.dart';

void main() {
  late bool? result;

  // La pantalla vive en un Navigator anidado, como dentro de la barra inferior.
  Future<void> open(WidgetTester t) async {
    result = null;
    await t.pumpWidget(
      MaterialApp(
        home: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async =>
                      result = await showDeleteAccountDialog(context),
                  child: const Text('Perfil'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Perfil'));
    await t.pumpAndSettle();
  }

  testWidgets('avisa que es para siempre y pide la contraseña', (t) async {
    await open(t);
    expect(find.text('¿Borrar tu cuenta?'), findsOneWidget);
    expect(find.textContaining('No se puede deshacer'), findsOneWidget);
    expect(find.text('Tu contraseña'), findsOneWidget);
  });

  testWidgets('sin contraseña no borra nada y lo dice', (t) async {
    await open(t);
    await t.tap(find.text('Borrar para siempre'));
    await t.pump();
    expect(find.text('Escribe tu contraseña para confirmar'), findsOneWidget);
    expect(find.text('¿Borrar tu cuenta?'), findsOneWidget); // sigue abierto
    expect(result, isNull);
  });

  testWidgets('cancelar cierra solo el diálogo y devuelve false', (t) async {
    await open(t);
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(result, isFalse);
    expect(find.text('¿Borrar tu cuenta?'), findsNothing);
    expect(find.text('Perfil'), findsOneWidget); // la pantalla no se cerró
  });
}
