import 'dart:async';
import 'dart:io';

import 'package:lensrelay_camera_sync/features/sync/domain/permanent_upload_exception.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/retryable_upload_exception.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_gateway.dart';

class MockUploadGateway implements UploadGateway {
  const MockUploadGateway({this.latency = const Duration(milliseconds: 180)});

  final Duration latency;

  @override
  Future<void> upload(File file, {required int attempt}) async {
    if (!await file.exists()) {
      throw PermanentUploadException('The local image file is missing.');
    }
    await Future<void>.delayed(latency);
    if (attempt == 1) {
      throw const RetryableUploadException(
        'Mock low-bandwidth timeout. WorkManager will retry automatically.',
      );
    }

    // Production seam: replace this mock with a multipart HTTP upload.
    // The durable queue and worker contract do not need to change.
  }
}
