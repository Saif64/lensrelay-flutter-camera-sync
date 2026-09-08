import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_cubit.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_state.dart';
import 'package:lensrelay_camera_sync/features/sync/presentation/widgets/queue_content.dart';
import 'package:lensrelay_camera_sync/features/sync/presentation/widgets/queue_message.dart';
import 'package:lensrelay_camera_sync/features/sync/presentation/widgets/upload_summary_card.dart';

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
                      UploadSummaryCard(state: state),
                      const SizedBox(height: 16),
                      if (state.message != null || state.error != null)
                        QueueMessage(
                          message: state.error ?? state.message!,
                          isError: state.error != null,
                          onDismiss: context.read<SyncCubit>().clearMessage,
                        ),
                      const SizedBox(height: 8),
                      QueueContent(state: state),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
