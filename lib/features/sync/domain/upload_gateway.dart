import 'dart:io';

abstract interface class UploadGateway {
  Future<void> upload(File file, {required int attempt});
}
