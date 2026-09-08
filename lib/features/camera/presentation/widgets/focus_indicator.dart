import 'package:flutter/material.dart';

class FocusIndicator extends StatelessWidget {
  const FocusIndicator({super.key});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 1.35, end: 1),
        duration: const Duration(milliseconds: 180),
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFB7FFDE), width: 2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Center(
            child: SizedBox.square(
              dimension: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFFB7FFDE),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      );
}
