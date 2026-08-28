import 'dart:io';

import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';
import 'package:lensrelay_camera_sync/features/sync/data/mock_upload_gateway.dart';
import 'package:lensrelay_camera_sync/features/sync/data/sync_engine.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_batch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporary;
  late BatchStore store;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('lensrelay-sync-test-');
    store = BatchStore(temporary);
    await store.initialize();
  });

  tearDown(() => temporary.delete(recursive: true));

  test('retry keeps batch locally and the next attempt completes', () async {
    final source = File('${temporary.path}/source.jpg');
    await source.writeAsBytes([1, 2, 3, 4]);
    final persisted = await store.importCapture(source.path);
    await store.enqueueBatch([persisted]);
    final engine = SyncEngine(
      store,
      const MockUploadGateway(latency: Duration.zero),
    );

    expect(await engine.synchronize(), isFalse);
    var batch = (await store.readAll()).single;
    expect(batch.status, UploadStatus.pending);
    expect(batch.attemptCount, 1);
    expect(batch.assets.single.uploaded, isFalse);
    expect(await File(batch.assets.single.path).exists(), isTrue);

    expect(await engine.synchronize(), isTrue);
    batch = (await store.readAll()).single;
    expect(batch.status, UploadStatus.uploaded);
    expect(batch.attemptCount, 2);
    expect(batch.assets.single.uploaded, isTrue);
  });

  test('queue is readable after reopening the store', () async {
    final source = File('${temporary.path}/source.jpg');
    await source.writeAsBytes([9, 8, 7]);
    final persisted = await store.importCapture(source.path);
    final queued = await store.enqueueBatch([persisted]);

    final reopened = BatchStore(temporary);
    final loaded = await reopened.readAll();

    expect(loaded.single.id, queued.id);
    expect(loaded.single.assets.single.path, persisted);
  });

  test('multiple batches survive reopening', () async {
    for (var index = 0; index < 2; index++) {
      final source = File('${temporary.path}/source-$index.jpg');
      await source.writeAsBytes([index]);
      final persisted = await store.importCapture(source.path);
      await store.enqueueBatch([persisted]);
    }

    final loaded = await BatchStore(temporary).readAll();

    expect(loaded, hasLength(2));
    expect(loaded.map((batch) => batch.id).toSet(), hasLength(2));
  });

  test('backup recovers a missing or corrupt manifest', () async {
    final source = File('${temporary.path}/recover.jpg');
    await source.writeAsBytes([4, 2]);
    final persisted = await store.importCapture(source.path);
    final queued = await store.enqueueBatch([persisted]);
    final manifest = File('${temporary.path}/upload-queue.json');

    await manifest.delete();
    expect((await store.readAll()).single.id, queued.id);

    await manifest.writeAsString('{not valid json');
    expect((await store.readAll()).single.id, queued.id);
  });

  test('partial upload resumes without sending completed assets twice',
      () async {
    final paths = <String>[];
    for (var index = 0; index < 2; index++) {
      final source = File('${temporary.path}/partial-$index.jpg');
      await source.writeAsBytes([index]);
      paths.add(await store.importCapture(source.path));
    }
    await store.enqueueBatch(paths);
    final gateway = _FailSecondAssetOnceGateway();
    final engine = SyncEngine(store, gateway);

    expect(await engine.synchronize(), isFalse);
    var batch = (await store.readAll()).single;
    expect(batch.uploadedCount, 1);

    expect(await engine.synchronize(), isTrue);
    batch = (await store.readAll()).single;
    expect(batch.status, UploadStatus.uploaded);
    expect(gateway.calls.where((path) => path == paths.first), hasLength(1));
    expect(gateway.calls.where((path) => path == paths.last), hasLength(2));
  });

  test('permanent failure waits for an explicit retry', () async {
    final missing = '${temporary.path}/missing.jpg';
    await store.enqueueBatch([missing]);
    final gateway = _CountingGateway(
      const PermanentUploadException('Missing file.'),
    );
    final engine = SyncEngine(store, gateway);

    expect(await engine.synchronize(), isTrue);
    expect((await store.readAll()).single.status, UploadStatus.failed);
    expect(await engine.synchronize(), isTrue);
    expect(gateway.calls, 1);
  });
}

class _FailSecondAssetOnceGateway implements UploadGateway {
  final calls = <String>[];
  var failed = false;

  @override
  Future<void> upload(File file, {required int attempt}) async {
    calls.add(file.path);
    if (calls.length == 2 && !failed) {
      failed = true;
      throw const RetryableUploadException('Retry the second asset.');
    }
  }
}

class _CountingGateway implements UploadGateway {
  _CountingGateway(this.error);

  final Exception error;
  var calls = 0;

  @override
  Future<void> upload(File file, {required int attempt}) async {
    calls++;
    throw error;
  }
}
