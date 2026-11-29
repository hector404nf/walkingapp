import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/features/profile/celebrate.dart';
import 'package:walkingapp/features/profile/profile_repository.dart';

void main() {
  late BuildContext screen;

  Future<void> pump(WidgetTester t) async {
    forgetSeenProfile();
    // Pantalla dentro de un Navigator anidado, como en la barra inferior.
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (context) {
                screen = context;
                return const Scaffold(body: Center(child: Text('Inicio')));
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('la primera vez solo recuerda: no celebra', (t) async {
    await pump(t);
    celebrateChanges(screen, const GameProfile(xp: 50, coins: 20));
    await t.pump();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('avisa el XP y las monedas ganadas', (t) async {
    await pump(t);
    celebrateChanges(screen, const GameProfile(xp: 10, coins: 5));
    celebrateChanges(screen, const GameProfile(xp: 30, coins: 15));
    await t.pump();
    expect(find.text('+20 XP · +10 monedas'), findsOneWidget);
  });

  testWidgets('gastar monedas no celebra', (t) async {
    await pump(t);
    celebrateChanges(screen, const GameProfile(xp: 10, coins: 400));
    celebrateChanges(screen, const GameProfile(xp: 10, coins: 100));
    await t.pump();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'subir de nivel abre el diálogo y cerrarlo no cierra la pantalla',
    (t) async {
      await pump(t);
      celebrateChanges(screen, const GameProfile(xp: 190));
      celebrateChanges(screen, const GameProfile(xp: 210)); // nivel 1 -> 2
      await t.pumpAndSettle();
      expect(find.text('¡Nivel 2!'), findsOneWidget);
      await t.tap(find.text('¡Genial!'));
      await t.pumpAndSettle();
      expect(find.text('¡Nivel 2!'), findsNothing);
      expect(find.text('Inicio'), findsOneWidget); // la pantalla sigue ahí
    },
  );

  testWidgets('tras cerrar sesión no celebra el perfil de otra persona', (
    t,
  ) async {
    await pump(t);
    celebrateChanges(screen, const GameProfile(xp: 10));
    forgetSeenProfile();
    celebrateChanges(screen, const GameProfile(xp: 900)); // otro usuario
    await t.pump();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
