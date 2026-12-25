import 'package:flutter/material.dart';

/// Primary call-to-action button.
class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, this.onPressed, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: onPressed,
        icon: icon == null ? null : Icon(icon, size: 18),
        label: Text(label, textAlign: TextAlign.center),
      );
}
