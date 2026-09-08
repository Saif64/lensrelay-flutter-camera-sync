import 'package:flutter/material.dart';

class QueueSectionTitle extends StatelessWidget {
  const QueueSectionTitle({required this.label, required this.count, super.key});
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(width: 8),
          Badge(label: Text('$count')),
        ],
      );
}
