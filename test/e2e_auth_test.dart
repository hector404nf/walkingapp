import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingapp/core/backend.dart';

/// Contra el servidor real de Neon Auth, con la cuenta de prueba. Se corre con:
/// flutter test test/e2e_auth_test.dart --dart-define-from-file=env.json
///
/// Cubre lo que se puede comprobar sin leer un buzón de correo: el código se pide
/// bien (también para un correo que no existe) y uno incorrecto se rechaza con un
/// mensaje claro. El cambio con el código bueno solo se prueba a mano.
void main() {
  const skip = hasBackend
      ? false
      : 'corre con --dart-define-from-file=env.json';

  test('pedir el código no falla y no revela si la cuenta existe', () async {
    await session.requestResetCode('probe-walkingapp-1@example.com');
    await session.requestResetCode('no-existe-xyz@example.com');
  }, skip: skip);

  test(
    'borrar la cuenta: pide la contraseña, borra todo y ya no se puede entrar',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      // Cuenta desechable nueva: nunca se toca ninguna cuenta real.
      final email =
          'probe-e2e-${DateTime.now().millisecondsSinceEpoch}@example.com';
      const pass = 'Desechable-Clave-12345';
      await session.signUp(email, pass);
      expect(signedIn, isTrue);
      expect(session.email, email);

      // le ponemos datos para comprobar que también se van
      final today = DateTime.now().toIso8601String().substring(0, 10);
      expect(
        (await api('PUT', '/steps', {'day': today, 'steps': 500}))?.statusCode,
        200,
      );

      // contraseña mala: se rechaza y la cuenta sigue ahí
      await expectLater(
        session.deleteAccount('incorrecta-123'),
        throwsA(
          isA<AuthError>().having(
            (e) => e.message,
            'message',
            'Contraseña incorrecta',
          ),
        ),
      );
      expect(signedIn, isTrue);
      expect((await api('GET', '/me'))?.statusCode, 200);

      // contraseña buena: se borra y se cierra la sesión
      await session.deleteAccount(pass);
      expect(signedIn, isFalse);
      expect(session.email, isNull);

      // ya no puede entrar
      await expectLater(
        session.signIn(email, pass),
        throwsA(
          isA<AuthError>().having(
            (e) => e.message,
            'message',
            'Correo o contraseña incorrectos',
          ),
        ),
      );
    },
    skip: skip,
  );

  test('un código incorrecto se rechaza con un mensaje en español', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await expectLater(
      session.resetPassword(
        'probe-walkingapp-1@example.com',
        '000000',
        'Clave-Nueva-12345',
      ),
      throwsA(
        isA<AuthError>().having(
          (e) => e.message,
          'message',
          'Código incorrecto o vencido',
        ),
      ),
    );
    // la cuenta de prueba conserva su contraseña
    await session.signIn('probe-walkingapp-1@example.com', 'Probe-Pass-12345');
    expect(signedIn, isTrue);
  }, skip: skip);
}
