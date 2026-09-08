import 'package:lensrelay_camera_sync/features/sync/application/sync_phase.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_batch.dart';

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
