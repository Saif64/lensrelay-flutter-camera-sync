import 'dart:async';

import 'package:lensrelay_camera_sync/features/sync/application/sync_scheduler.dart';
import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_batch.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SyncPhase { loading, ready, error }

class SyncState {
  const SyncState({
    this.phase = SyncPhase.loading,
    this.batches = const [],
    this.isScheduling = false,
    this.message,
    this.error,
  });

  final SyncPhase phase;
  final List<UploadBatch> batches;
  final bool isScheduling;
  final String? message;
  final String? error;

  int get pendingCount => batches.where((batch) => batch.isPending).length;
  int get uploadedCount => batches.where((batch) => !batch.isPending).length;
  int get totalImages =>
      batches.fold(0, (sum, batch) => sum + batch.assets.length);
  int get uploadedImages =>
      batches.fold(0, (sum, batch) => sum + batch.uploadedCount);
  double get progress => totalImages == 0 ? 0 : uploadedImages / totalImages;

  SyncState copyWith({
    SyncPhase? phase,
    List<UploadBatch>? batches,
    bool? isScheduling,
    String? message,
    String? error,
    bool clearMessage = false,
    bool clearError = false,
  }) =>
      SyncState(
        phase: phase ?? this.phase,
        batches: List.unmodifiable(batches ?? this.batches),
        isScheduling: isScheduling ?? this.isScheduling,
        message: clearMessage ? null : message ?? this.message,
        error: clearError ? null : error ?? this.error,
      );
}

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
