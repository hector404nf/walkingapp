import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const authUrl = String.fromEnvironment('NEON_AUTH_URL');
const apiUrl = String.fromEnvironment('NEON_API_URL');

/// Sin --dart-define (o en web, donde el navegador no deja fijar la cookie de
/// sesión) la app corre en modo invitado local.
const hasBackend = !kIsWeb && authUrl != '' && apiUrl != '';

/// Error de login con un mensaje listo para mostrar.
class AuthError implements Exception {
  AuthError(this.message);
  final String message;
}

/// Sesión de Neon Auth: guarda la cookie de sesión y la cambia por un JWT corto
/// que la función `api` verifica.
class Session {
  static const _key = 'neon_session';
  static const _cookie = '__Secure-neon-auth.session_token';
  // Neon Auth exige Origin; localhost viene aprobado por defecto.
  static const _origin = {'Origin': 'http://localhost:3000'};
  static const _messages = {
    'INVALID_EMAIL_OR_PASSWORD': 'Correo o contraseña incorrectos',
    'USER_ALREADY_EXISTS': 'Ese correo ya tiene cuenta',
    'USER_ALREADY_EXISTS_USE_ANOTHER_EMAIL': 'Ese correo ya tiene cuenta',
    'PASSWORD_TOO_SHORT': 'La contraseña es muy corta',
    'INVALID_OTP': 'Código incorrecto o vencido',
    'OTP_EXPIRED': 'El código venció: pide uno nuevo',
    'TOO_MANY_ATTEMPTS': 'Demasiados intentos: pide un código nuevo',
  };

  final _store = const FlutterSecureStorage();
  static const _emailKey = 'neon_email';
  String? _session, _jwt, _email;
  DateTime _jwtExp = DateTime(0);

  bool get signedIn => _session != null;

  /// Correo de quien tiene la sesión iniciada (null sin sesión). Sirve para saber
  /// de quién es cada caminata en cola.
  String? get email => _email;

  Future<void> load() async {
    _session = await _store.read(key: _key);
    _email = await _store.read(key: _emailKey);
  }

  Future<void> signIn(String email, String pass) =>
      _auth('sign-in/email', {'email': email, 'password': pass});

  Future<void> signUp(String email, String pass) => _auth('sign-up/email', {
    'email': email,
    'password': pass,
    'name': email.split('@').first,
  });

  /// Pide un código de 6 dígitos por correo para recuperar la contraseña.
  /// El servidor responde igual exista o no la cuenta (no revela qué correos hay).
  Future<void> requestResetCode(String email) async {
    final r = await http.post(
      Uri.parse('$authUrl/email-otp/send-verification-otp'),
      headers: {'content-type': 'application/json', ..._origin},
      body: jsonEncode({'email': email, 'type': 'forget-password'}),
    );
    if (r.statusCode != 200) {
      throw AuthError('No pudimos enviar el código, intenta de nuevo');
    }
  }

  /// Cambia la contraseña con el código recibido por correo.
  Future<void> resetPassword(String email, String code, String newPass) async {
    final r = await http.post(
      Uri.parse('$authUrl/email-otp/reset-password'),
      headers: {'content-type': 'application/json', ..._origin},
      body: jsonEncode({'email': email, 'otp': code, 'password': newPass}),
    );
    if (r.statusCode != 200) {
      var msg = 'No pudimos cambiar la contraseña, intenta de nuevo';
      try {
        final m = jsonDecode(r.body) as Map;
        msg = _messages[m['code']] ?? msg;
      } catch (_) {}
      throw AuthError(msg);
    }
  }

  Future<void> _auth(String path, Map<String, String> body) async {
    final r = await http.post(
      Uri.parse('$authUrl/$path'),
      headers: {'content-type': 'application/json', ..._origin},
      body: jsonEncode(body),
    );
    if (r.statusCode != 200) {
      var msg = 'No pudimos entrar, intenta de nuevo';
      try {
        final m = jsonDecode(r.body) as Map;
        msg = _messages[m['code']] ?? m['message'] as String? ?? msg;
      } catch (_) {}
      throw AuthError(msg);
    }
    final m = RegExp(
      '${RegExp.escape(_cookie)}=([^;]+)',
    ).firstMatch(r.headers['set-cookie'] ?? '');
    // Sin cookie: la cuenta existe pero falta confirmar el correo.
    if (m == null) throw AuthError('Revisa tu correo para confirmar la cuenta');
    _session = m.group(1);
    _email = body['email']?.toLowerCase();
    _jwt = null;
    await _store.write(key: _key, value: _session);
    await _store.write(key: _emailKey, value: _email);
  }

  /// JWT vigente (se renueva solo); null sin sesión o sin conexión.
  Future<String?> token() async {
    if (_session == null) return null;
    if (_jwt != null && DateTime.now().isBefore(_jwtExp)) return _jwt;
    final r = await http.get(
      Uri.parse('$authUrl/token'),
      headers: {'Cookie': '$_cookie=$_session', ..._origin},
    );
    if (r.statusCode == 401) {
      await signOut();
      return null;
    }
    if (r.statusCode != 200) return null;
    _jwt = (jsonDecode(r.body) as Map)['token'] as String?;
    // El JWT dura 15 min; se renueva a los 10.
    _jwtExp = DateTime.now().add(const Duration(minutes: 10));
    if (_jwt == null) await signOut();
    return _jwt;
  }

  void forgetToken() => _jwt = null;

  /// Borra la cuenta y todos sus datos (pide la contraseña). Después cierra la sesión.
  Future<void> deleteAccount(String password) async {
    final r = await api('DELETE', '/me', {'password': password});
    if (r == null) {
      throw AuthError('Inicia sesión de nuevo para borrar tu cuenta');
    }
    if (r.statusCode == 403) throw AuthError('Contraseña incorrecta');
    if (r.statusCode != 200) {
      throw AuthError('No pudimos borrar la cuenta, intenta de nuevo');
    }
    await signOut();
  }

  Future<void> signOut() async {
    final s = _session;
    _session = _jwt = _email = null;
    await _store.delete(key: _key);
    await _store.delete(key: _emailKey);
    if (s == null) return;
    try {
      await http.post(
        Uri.parse('$authUrl/sign-out'),
        headers: {
          'content-type': 'application/json',
          'Cookie': '$_cookie=$s',
          ..._origin,
        },
        body: '{}',
      );
    } catch (_) {
      // Sin red: la sesión local ya se borró.
    }
  }
}

final session = Session();

/// Hay sesión iniciada (siempre false sin backend).
bool get signedIn => hasBackend && session.signedIn;

/// Llama a la función `api` con el JWT. null si no hay sesión; lanza si no hay red.
Future<http.Response?> api(String method, String path, [Object? body]) async {
  for (var attempt = 0; attempt < 2; attempt++) {
    final t = await session.token();
    if (t == null) return null;
    final h = {
      'authorization': 'Bearer $t',
      'content-type': 'application/json',
    };
    final u = Uri.parse('$apiUrl$path');
    final r = await switch (method) {
      'GET' => http.get(u, headers: h),
      'POST' => http.post(u, headers: h, body: jsonEncode(body)),
      'DELETE' => http.delete(u, headers: h, body: jsonEncode(body)),
      _ => http.put(u, headers: h, body: jsonEncode(body)),
    }.timeout(const Duration(seconds: 20));
    if (r.statusCode == 401 && attempt == 0) {
      session
          .forgetToken(); // el JWT pudo vencer: se pide uno nuevo y se reintenta
      continue;
    }
    return r;
  }
  return null;
}
