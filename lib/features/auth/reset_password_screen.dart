import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/backend.dart';
import '../../core/pipo.dart';
import '../../core/theme.dart';

/// Recuperar la contraseña: 1) se pide un código por correo, 2) se escribe el
/// código y la contraseña nueva.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pass = TextEditingController();
  bool _codeSent = false, _busy = false;
  String? _msg;
  bool _msgIsError = true;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _say(String text, {bool error = true}) => setState(() {
    _msg = text;
    _msgIsError = error;
  });

  /// Corre [action] con el botón bloqueado y traduce los errores a un mensaje.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      await action();
    } on AuthError catch (e) {
      _say(e.message);
    } catch (_) {
      _say('No pudimos conectar. Revisa tu internet');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      _say('Escribe tu correo');
      return;
    }
    await _run(() async {
      await session.requestResetCode(email);
      if (!mounted) return;
      setState(() => _codeSent = true);
      _say(
        'Si ese correo tiene cuenta, te enviamos un código de 6 dígitos.',
        error: false,
      );
    });
  }

  Future<void> _change() async {
    final code = _code.text.trim();
    if (code.length != 6) {
      _say('El código tiene 6 dígitos');
      return;
    }
    if (_pass.text.length < 8) {
      _say('Usa una contraseña de 8 letras o más');
      return;
    }
    await _run(() async {
      await session.resetPassword(_email.text.trim(), code, _pass.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listo: ya puedes entrar con tu nueva contraseña'),
        ),
      );
      context.go('/login');
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: Colors.transparent),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        children: [
          const Center(child: Pipo(size: 88)),
          const SizedBox(height: 12),
          const Text(
            'Recupera tu contraseña',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _email,
            enabled: !_codeSent,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Correo'),
          ),
          if (_codeSent) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Código de 6 dígitos',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pass,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              decoration: const InputDecoration(labelText: 'Contraseña nueva'),
              onSubmitted: (_) => _change(),
            ),
          ],
          if (_msg != null) ...[
            const SizedBox(height: 12),
            Text(
              _msg!,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _msgIsError ? AppColors.coral : AppColors.primary,
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy ? null : (_codeSent ? _change : _sendCode),
            child: Text(_codeSent ? 'Cambiar contraseña' : 'Enviar código'),
          ),
          if (_codeSent)
            TextButton(
              onPressed: _busy ? null : _sendCode,
              child: const Text('Enviar el código otra vez'),
            ),
        ],
      ),
    ),
  );
}
