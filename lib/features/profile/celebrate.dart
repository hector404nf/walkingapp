import 'package:flutter/material.dart';

import 'my_pipo.dart';
import 'profile_repository.dart';

/// Último perfil visto: con él se nota qué subió desde la vez anterior.
GameProfile? _seen;

/// Al cerrar sesión: el siguiente perfil es de otra persona y no debe celebrarse.
void forgetSeenProfile() => _seen = null;

/// Celebra lo que subió desde la última vez que se vio el perfil: un aviso con el
/// XP y las monedas ganadas, y un diálogo con Pipo si cambió el nivel.
/// La primera vez solo recuerda el perfil (no hay con qué comparar).
void celebrateChanges(BuildContext context, GameProfile now) {
  final before = _seen;
  _seen = now;
  if (before == null) return;

  if (now.level > before.level) {
    showDialog<void>(
      context: context,
      // El diálogo se cierra con su propio contexto (ver confirmRedeem).
      builder: (dialogContext) => AlertDialog(
        title: Text('¡Nivel ${now.level}!', textAlign: TextAlign.center),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MyPipo(size: 96),
            SizedBox(height: 8),
            Text('Subiste de nivel. ¡Sigue así!', textAlign: TextAlign.center),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('¡Genial!'),
          ),
        ],
      ),
    );
    return;
  }

  final xp = now.xp - before.xp, coins = now.coins - before.coins;
  if (xp > 0 || coins > 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          [if (xp > 0) '+$xp XP', if (coins > 0) '+$coins monedas'].join(' · '),
        ),
      ),
    );
  }
}
