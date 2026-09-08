import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_cubit.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_batch.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_status.dart';
import 'package:lensrelay_camera_sync/features/sync/presentation/widgets/upload_thumbnail.dart';

class UploadBatchCard extends StatelessWidget {
  const UploadBatchCard({required this.batch, super.key});
  final UploadBatch batch;

  @override
  Widget build(BuildContext context) {
    final presentation = _status(context, batch.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UploadThumbnail(batch: batch),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batch ${batch.id.substring(batch.id.length - 6).toUpperCase()}',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${batch.assets.length} images · attempt ${batch.attemptCount}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: presentation.color.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    presentation.label,
                    style: TextStyle(
                      color: presentation.color,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .7,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: batch.progress,
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '${batch.uploadedCount} of ${batch.assets.length} uploaded',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            if (batch.lastError != null) ...[
              const SizedBox(height: 10),
              Text(
                batch.lastError!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: batch.status == UploadStatus.failed
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
              ),
            ],
            if (batch.status == UploadStatus.failed) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => context.read<SyncCubit>().retryBatch(batch.id),
                icon: const Icon(Icons.replay),
                label: const Text('Retry batch'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

({String label, Color color}) _status(
  BuildContext context,
  UploadStatus status,
) =>
    switch (status) {
      UploadStatus.pending => (
          label: 'WAITING',
          color: Theme.of(context).colorScheme.tertiary,
        ),
      UploadStatus.uploading => (
          label: 'SYNCING',
          color: Theme.of(context).colorScheme.primary,
        ),
      UploadStatus.uploaded => (
          label: 'SYNCED',
          color: Theme.of(context).colorScheme.primary,
        ),
      UploadStatus.failed => (
          label: 'ACTION NEEDED',
          color: Theme.of(context).colorScheme.error,
        ),
    };
