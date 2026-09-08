import 'package:flutter/material.dart';

class ViewfinderGradient extends StatelessWidget {
  const ViewfinderGradient({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xB3000000),
                Colors.transparent,
                Color(0xC9000000)
              ],
              stops: [0, .33, 1],
            ),
          ),
        ),
      );
}
