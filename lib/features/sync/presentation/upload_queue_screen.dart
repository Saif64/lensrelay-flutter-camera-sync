import 'dart:io';

import 'package:lensrelay_camera_sync/features/sync/application/sync_cubit.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_batch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UploadQueueScreen extends StatelessWidget {
  const UploadQueueScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: BlocBuilder<SyncCubit, SyncState>(
          builder: (context, state) => RefreshIndicator(
            onRefresh: context.read<SyncCubit>().refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                const SliverAppBar.large(
                  floating: true,
                  title: Text('Upload control'),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverList.list(
                    children: [
                      _SummaryCard(state: state),
                      const SizedBox(height: 16),
                      if (state.message != null || state.error != null)
                        _QueueMessage(
                          message: state.error ?? state.message!,
                          isError: state.error != null,
                          onDismiss: context.read<SyncCubit>().clearMessage,
                        ),
                      const SizedBox(height: 8),
                      _QueueContent(state: state),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.state});
  final SyncState state;

  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(
          context,
        ).colorScheme.primaryContainer.withValues(alpha: .45),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      Icons.sync_lock,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resilient queue',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        Text(
                          '${state.pendingCount} pending · ${state.uploadedCount} completed',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: state.isScheduling
                        ? null
                        : context.read<SyncCubit>().retryNow,
                    icon: state.isScheduling
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: state.progress,
                  minHeight: 8,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${state.uploadedImages} / ${state.totalImages} images'),
                  Text('${(state.progress * 100).round()}%'),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.wifi_tethering,
                    size: 18,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'The first mock attempt times out by design. WorkManager keeps the files and retries with network, battery, and storage constraints.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _QueueContent extends StatelessWidget {
  const _QueueContent({required this.state});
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
      return _EmptyQueue(
        icon: Icons.warning_amber_rounded,
        title: 'Queue could not be read',
        message: state.error ?? 'Pull down to retry.',
      );
    }
    if (state.batches.isEmpty) {
      return const _EmptyQueue(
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
        _SectionTitle(label: 'PENDING UPLOADS', count: pending.length),
        const SizedBox(height: 8),
        if (pending.isEmpty)
          const Text('No batches are waiting for upload.')
        else
          ...pending.map(
            (batch) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _BatchCard(batch: batch),
            ),
          ),
        if (completed.isNotEmpty) ...[
          const SizedBox(height: 12),
          _SectionTitle(label: 'COMPLETED', count: completed.length),
          const SizedBox(height: 8),
          ...completed.take(5).map(
                (batch) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BatchCard(batch: batch),
                ),
              ),
        ],
      ],
    );
  }
}

class _BatchCard extends StatelessWidget {
  const _BatchCard({required this.batch});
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
                _Thumbnail(batch: batch),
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

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.batch});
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.count});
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

class _EmptyQueue extends StatelessWidget {
  const _EmptyQueue({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
        child: Column(
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 18),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
}

class _QueueMessage extends StatelessWidget {
  const _QueueMessage({
    required this.message,
    required this.isError,
    required this.onDismiss,
  });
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
