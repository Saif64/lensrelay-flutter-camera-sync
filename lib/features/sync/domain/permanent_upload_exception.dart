class PermanentUploadException implements Exception {
  const PermanentUploadException(this.message);
  final String message;
  @override
  String toString() => message;
}
