import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_batch.dart';

class UploadThumbnail extends StatelessWidget {
  const UploadThumbnail({required this.batch, super.key});
  final UploadBatch batch;

  @override
  Widget build(BuildContext context) => Container(
        width: 58,
        height: 58,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: batch.assets.isEmpty
            ? const Icon(Icons.image_not_supported_outlined)
            : Image.file(
                File(batch.assets.first.path),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.broken_image_outlined),
              ),
      );
}
