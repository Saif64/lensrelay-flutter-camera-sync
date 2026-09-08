import 'dart:io';

import 'package:flutter/material.dart';

class DraftPreview extends StatelessWidget {
  const DraftPreview({required this.paths, super.key});
  final List<String> paths;

  @override
  Widget build(BuildContext context) => Container(
        width: 64,
        height: 64,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: paths.isEmpty
            ? const Icon(Icons.photo_library_outlined, color: Colors.white54)
            : Image.file(
                File(paths.last),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54),
              ),
      );
}
