import 'package:flutter/material.dart';

class MessagePill extends StatelessWidget {
  const MessagePill({required this.message, required this.onDismiss, super.key});
  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF14231F).withValues(alpha: .94),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.white24),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          child: Row(
            children: [
              const Icon(Icons.info_outline,
                  color: Color(0xFF65E8C5), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child:
                    Text(message, style: const TextStyle(color: Colors.white)),
              ),
              IconButton(
                onPressed: onDismiss,
                icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                tooltip: 'Dismiss',
              ),
            ],
          ),
        ),
      );
}
