import 'package:flutter/material.dart';

import '../../core/backend.dart';
import '../../core/theme.dart';
import '../walk/walks_repository.dart';

/// Pide la contraseña y borra la cuenta con todos sus datos. true si se borró.
Future<bool> showDeleteAccountDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      // Mientras borra no se puede cerrar tocando afuera.
      barrierDismissible: false,
      builder: (_) => const _DeleteAccountDialog(),
    ) ??
    false;

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_pass.text.isEmpty) {
      setState(() => _error = 'Escribe tu contraseña para confirmar');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final mail = session.email;
      await session.deleteAccount(_pass.text);
      // También se olvidan las caminatas de esta cuenta que estaban en cola.
      if (mail != null) await forgetPendingWalks(mail);
      // El diálogo se cierra con su propio contexto (ver confirmRedeem).
      if (mounted) Navigator.pop(context, true);
    } on AuthError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No pudimos conectar. Revisa tu internet');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('¿Borrar tu cuenta?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Se borran para siempre tu cuenta, tus caminatas, tus pasos, tus monedas '
          'y tus premios. No se puede deshacer.',
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _pass,
          enabled: !_busy,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Tu contraseña'),
          onSubmitted: (_) => _delete(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.coral,
            ),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context, false),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _busy ? null : _delete,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.coral,
          minimumSize: const Size(0, 48),
        ),
        child: Text(_busy ? 'Borrando…' : 'Borrar para siempre'),
      ),
    ],
  );
}
