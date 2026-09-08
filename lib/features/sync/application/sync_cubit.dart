import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_phase.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_scheduler.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_state.dart';
import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';

class SyncCubit extends Cubit<SyncState> {
  SyncCubit(this.store, this.scheduler) : super(const SyncState());

  final BatchStore store;
  final SyncScheduler scheduler;
  Timer? _refreshTimer;

  Future<void> start() async {
    await refresh();
    _refreshTimer ??= Timer.periodic(
      const Duration(seconds: 2),
      (_) => refresh(silent: true),
    );
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(phase: SyncPhase.loading, clearError: true));
    }
    try {
      final batches = await store.readAll();
      emit(
        state.copyWith(
          phase: SyncPhase.ready,
          batches: batches,
          clearError: true,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          phase: SyncPhase.error,
          error: 'The local queue could not be read. Pull down to retry.',
        ),
      );
    }
  }

  Future<void> retryNow() async {
    emit(
      state.copyWith(isScheduling: true, clearMessage: true, clearError: true),
    );
    try {
      await scheduler.schedule(force: true);
      emit(
        state.copyWith(
          isScheduling: false,
          message:
              'Retry scheduled. It will run when the network is connected.',
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          isScheduling: false,
          error:
              'Background sync could not be scheduled. The local files are unchanged.',
        ),
      );
    }
  }

  Future<void> retryBatch(String id) async {
    await store.retryBatch(id);
    await retryNow();
    await refresh(silent: true);
  }

  void clearMessage() =>
      emit(state.copyWith(clearMessage: true, clearError: true));

  @override
  Future<void> close() async {
    _refreshTimer?.cancel();
    return super.close();
  }
}
