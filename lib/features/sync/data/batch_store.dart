import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:lensrelay_camera_sync/features/sync/domain/captured_asset.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_batch.dart';
import 'package:lensrelay_camera_sync/features/sync/domain/upload_status.dart';
import 'package:path_provider/path_provider.dart';

class BatchStore {
  BatchStore(this.rootDirectory);

  final Directory rootDirectory;

  File get _manifest => File('${rootDirectory.path}/upload-queue.json');
  File get _backup => File('${rootDirectory.path}/upload-queue.backup.json');
  File get _lockFile => File('${rootDirectory.path}/upload-queue.lock');
  Directory get _captureDirectory =>
      Directory('${rootDirectory.path}/captures');

  static Future<BatchStore> open() async {
    final support = await getApplicationSupportDirectory();
    final store = BatchStore(Directory('${support.path}/lensrelay'));
    await store.initialize();
    return store;
  }

  Future<void> initialize() async {
    await rootDirectory.create(recursive: true);
    await _captureDirectory.create(recursive: true);
  }

  Future<List<UploadBatch>> readAll() => _withLock(_readUnlocked);

  Future<String> importCapture(String sourcePath) async {
    await initialize();
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileSystemException('Captured image no longer exists', sourcePath);
    }
    final id = _newId();
    final destination = File('${_captureDirectory.path}/$id.jpg');
    await source.copy(destination.path);
    if (source.absolute.path != destination.absolute.path) {
      await source.delete().catchError((_) => source);
    }
    return destination.path;
  }

  Future<UploadBatch> enqueueBatch(List<String> imagePaths) {
    if (imagePaths.isEmpty) {
      throw ArgumentError.value(imagePaths, 'imagePaths', 'Batch is empty');
    }
    return _withLock(() async {
      final batches = await _readUnlocked();
      final now = DateTime.now().toUtc();
      final batch = UploadBatch(
        id: _newId(),
        createdAt: now,
        assets: List.unmodifiable(
          imagePaths.asMap().entries.map(
                (entry) => CapturedAsset(
                  id: '${now.microsecondsSinceEpoch}-${entry.key}',
                  path: entry.value,
                  capturedAt: now,
                ),
              ),
        ),
      );
      await _writeUnlocked([batch, ...batches]);
      return batch;
    });
  }

  Future<void> replaceBatch(UploadBatch replacement) => _withLock(() async {
        final batches = await _readUnlocked();
        final index = batches.indexWhere((batch) => batch.id == replacement.id);
        if (index == -1) return;
        final updated = [...batches]..[index] = replacement;
        await _writeUnlocked(updated);
      });

  Future<void> retryBatch(String id) => _withLock(() async {
        final batches = await _readUnlocked();
        final index = batches.indexWhere((batch) => batch.id == id);
        if (index == -1) return;
        batches[index] = batches[index].copyWith(
          status: UploadStatus.pending,
          lastError: null,
        );
        await _writeUnlocked(batches);
      });

  Future<T> _withLock<T>(Future<T> Function() action) async {
    await initialize();
    final handle = await _lockFile.open(mode: FileMode.append);
    await handle.lock(FileLock.exclusive);
    try {
      return await action();
    } finally {
      await handle.unlock();
      await handle.close();
    }
  }

  Future<List<UploadBatch>> _readUnlocked() async {
    if (await _manifest.exists()) {
      try {
        return _decode(await _manifest.readAsString());
      } on Object {
        if (!await _backup.exists()) rethrow;
      }
    }
    if (await _backup.exists()) {
      return _decode(await _backup.readAsString());
    }
    return <UploadBatch>[];
  }

  List<UploadBatch> _decode(String source) {
    final json = jsonDecode(source) as List<Object?>;
    return json
        .map(
          (batch) => UploadBatch.fromJson(
            (batch! as Map<Object?, Object?>).cast<String, Object?>(),
          ),
        )
        .toList(growable: true);
  }

  Future<void> _writeUnlocked(List<UploadBatch> batches) async {
    final temporary = File('${_manifest.path}.tmp');
    final encoded = jsonEncode(batches.map((batch) => batch.toJson()).toList());
    await temporary.writeAsString(encoded, flush: true);
    if (await _manifest.exists()) {
      await _manifest.copy(_backup.path);
    }
    try {
      // Android and iOS replace the destination atomically on rename.
      await temporary.rename(_manifest.path);
    } on FileSystemException {
      // Fallback for platforms that reject replacing an existing file. The backup
      // keeps the queue recoverable if the process stops between delete and rename.
      if (await _manifest.exists()) await _manifest.delete();
      await temporary.rename(_manifest.path);
    }
    await _manifest.copy(_backup.path);
  }

  String _newId() {
    final random =
        Random.secure().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '${DateTime.now().microsecondsSinceEpoch}-$random';
  }
}
