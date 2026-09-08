import 'dart:async';
import 'dart:io';

import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/permanent_upload_exception.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/retryable_upload_exception.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_gateway.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_status.dart';

class SyncEngine {
  const SyncEngine(this.store, this.gateway);

  final BatchStore store;
  final UploadGateway gateway;

  Future<bool> synchronize() async {
    // `uploading` is included so a worker killed mid-batch can resume. A permanent
    // failure is retried only after an explicit user action resets it to pending.
    final pending = (await store.readAll()).where((batch) => batch.needsSync);
    var shouldRetry = false;

    for (final original in pending) {
      var batch = original.copyWith(
        status: UploadStatus.uploading,
        attemptCount: original.attemptCount + 1,
        lastError: null,
      );
      await store.replaceBatch(batch);

      try {
        for (var index = 0; index < batch.assets.length; index++) {
          final asset = batch.assets[index];
          if (asset.uploaded) continue;
          await gateway.upload(File(asset.path), attempt: batch.attemptCount);
          final assets = [...batch.assets]..[index] =
              asset.copyWith(uploaded: true);
          batch = batch.copyWith(assets: assets);
          await store.replaceBatch(batch);
        }
        batch = batch.copyWith(status: UploadStatus.uploaded, lastError: null);
        await store.replaceBatch(batch);
      } on RetryableUploadException catch (error) {
        shouldRetry = true;
        await store.replaceBatch(
          batch.copyWith(
            status: UploadStatus.pending,
            lastError: error.message,
          ),
        );
      } on PermanentUploadException catch (error) {
        await store.replaceBatch(
          batch.copyWith(status: UploadStatus.failed, lastError: error.message),
        );
      } on SocketException catch (error) {
        shouldRetry = true;
        await store.replaceBatch(
          batch.copyWith(
            status: UploadStatus.pending,
            lastError: 'Network unavailable: ${error.message}',
          ),
        );
      } on TimeoutException {
        shouldRetry = true;
        await store.replaceBatch(
          batch.copyWith(
            status: UploadStatus.pending,
            lastError: 'Upload timed out. Waiting for a stable connection.',
          ),
        );
      }
    }

    return !shouldRetry;
  }
}
