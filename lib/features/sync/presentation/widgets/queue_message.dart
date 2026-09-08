import 'package:flutter/material.dart';

class QueueMessage extends StatelessWidget {
  const QueueMessage({
    required this.message,
    required this.isError,
    required this.onDismiss, super.key});
  final String message;
  final bool isError;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Material(
        color: isError
            ? Theme.of(context).colorScheme.errorContainer
            : Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          child: Row(
            children: [
              Icon(isError ? Icons.error_outline : Icons.info_outline),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
              IconButton(onPressed: onDismiss, icon: const Icon(Icons.close)),
            ],
          ),
        ),
      );
}
