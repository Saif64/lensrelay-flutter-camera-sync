import 'package:flutter/material.dart';

class GlassButton extends StatelessWidget {
  const GlassButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed, super.key});
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon),
        color: Colors.white,
        style: IconButton.styleFrom(
          backgroundColor: Colors.black.withValues(alpha: .44),
          side: const BorderSide(color: Colors.white24),
          minimumSize: const Size.square(48),
        ),
      );
}
