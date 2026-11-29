import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/backend.dart';
import '../../core/pipo.dart';
import '../../core/theme.dart';

/// Entrar o crear cuenta con correo y contraseña.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.signUp = false});
  final bool signUp;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  late bool _signUp = widget.signUp;
  bool _busy = false;
  String? _msg;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim(), pass = _pass.text;
    // Al crear la cuenta el servidor pide 8 o más; al entrar solo que no esté vacía.
    if (!email.contains('@') || pass.length < (_signUp ? 8 : 1)) {
      setState(
        () => _msg = _signUp
            ? 'Usa un correo válido y una contraseña de 8 letras o más'
            : 'Escribe tu correo y tu contraseña',
      );
      return;
    }
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      if (_signUp) {
        await session.signUp(email, pass);
      } else {
        await session.signIn(email, pass);
      }
      if (mounted) context.go('/home');
    } on AuthError catch (e) {
      setState(() => _msg = e.message);
    } catch (_) {
      setState(() => _msg = 'No pudimos conectar. Revisa tu internet');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
        children: [
          const Center(child: Pipo(size: 96)),
          const SizedBox(height: 12),
          Text(
            _signUp ? 'Crea tu cuenta' : '¡Qué bueno verte!',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Correo'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Contraseña'),
            onSubmitted: (_) => _submit(),
          ),
          if (_msg != null) ...[
            const SizedBox(height: 12),
            Text(
              _msg!,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.coral,
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_signUp ? 'Crear cuenta' : 'Entrar'),
          ),
          TextButton(
            onPressed: () => setState(() {
              _signUp = !_signUp;
              _msg = null;
            }),
            child: Text(
              _signUp ? 'Ya tengo cuenta' : 'No tengo cuenta, crear una',
            ),
          ),
          if (!_signUp)
            TextButton(
              onPressed: () => context.push('/reset'),
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
        ],
      ),
    ),
  );
}
