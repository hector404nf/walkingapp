import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pipo.dart';
import 'profile_repository.dart';

/// Pipo con los premios que el usuario ya canjeó (ids de api.ts: hat, explorer).
// ponytail: se lleva puesto todo lo que se tiene; elegir qué ponerse va si hay más premios.
class MyPipo extends ConsumerWidget {
  const MyPipo({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = ref.watch(profileProvider).value?.rewards ?? const <String>[];
    return Pipo(
      size: size,
      hat: owned.contains('hat'),
      scarf: owned.contains('explorer'),
    );
  }
}
