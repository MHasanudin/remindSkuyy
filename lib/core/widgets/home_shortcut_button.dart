import 'package:flutter/material.dart';
import 'package:remindskuyy/core/routing/app_router.dart';

class HomeShortcutButton extends StatelessWidget {
  const HomeShortcutButton({
    super.key,
    this.compact = false,
    this.enabled = true,
  });

  final bool compact;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final onPressed = enabled ? context.goHome : null;

    if (compact) {
      return IconButton.filledTonal(
        onPressed: onPressed,
        tooltip: 'Kembali ke beranda',
        icon: const Icon(Icons.home_rounded),
      );
    }

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.home_rounded),
      label: const Text('Beranda'),
    );
  }
}
