import 'package:flutter/material.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_phase.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_state.dart';
import 'package:lensrelay_camera_sync/features/sync/presentation/widgets/empty_queue.dart';
import 'package:lensrelay_camera_sync/features/sync/presentation/widgets/queue_section_title.dart';
import 'package:lensrelay_camera_sync/features/sync/presentation/widgets/upload_batch_card.dart';

class QueueContent extends StatelessWidget {
  const QueueContent({required this.state, super.key});
  final SyncState state;

  @override
  Widget build(BuildContext context) {
    if (state.phase == SyncPhase.loading && state.batches.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.phase == SyncPhase.error && state.batches.isEmpty) {
      return EmptyQueue(
        icon: Icons.warning_amber_rounded,
        title: 'Queue could not be read',
        message: state.error ?? 'Pull down to retry.',
      );
    }
    if (state.batches.isEmpty) {
      return const EmptyQueue(
        icon: Icons.cloud_done_outlined,
        title: 'Queue is clear',
        message:
            'Capture several frames, then queue them as one durable batch.',
      );
    }

    final pending = state.batches.where((batch) => batch.isPending).toList();
    final completed = state.batches.where((batch) => !batch.isPending).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QueueSectionTitle(label: 'PENDING UPLOADS', count: pending.length),
        const SizedBox(height: 8),
        if (pending.isEmpty)
          const Text('No batches are waiting for upload.')
        else
          ...pending.map(
            (batch) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: UploadBatchCard(batch: batch),
            ),
          ),
        if (completed.isNotEmpty) ...[
          const SizedBox(height: 12),
          QueueSectionTitle(label: 'COMPLETED', count: completed.length),
          const SizedBox(height: 8),
          ...completed.take(5).map(
                (batch) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: UploadBatchCard(batch: batch),
                ),
              ),
        ],
      ],
    );
  }
}
