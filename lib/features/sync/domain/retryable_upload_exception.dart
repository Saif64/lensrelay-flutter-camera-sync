class RetryableUploadException implements Exception {
  const RetryableUploadException(this.message);
  final String message;
  @override
  String toString() => message;
}
