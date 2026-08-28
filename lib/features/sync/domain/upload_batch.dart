enum UploadStatus { pending, uploading, uploaded, failed }

class CapturedAsset {
  const CapturedAsset({
    required this.id,
    required this.path,
    required this.capturedAt,
    this.uploaded = false,
  });

  final String id;
  final String path;
  final DateTime capturedAt;
  final bool uploaded;

  CapturedAsset copyWith({bool? uploaded}) => CapturedAsset(
        id: id,
        path: path,
        capturedAt: capturedAt,
        uploaded: uploaded ?? this.uploaded,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'path': path,
        'capturedAt': capturedAt.toUtc().toIso8601String(),
        'uploaded': uploaded,
      };

  factory CapturedAsset.fromJson(Map<String, Object?> json) => CapturedAsset(
        id: json['id']! as String,
        path: json['path']! as String,
        capturedAt: DateTime.parse(json['capturedAt']! as String),
        uploaded: json['uploaded'] as bool? ?? false,
      );
}

const _unchanged = Object();

class UploadBatch {
  const UploadBatch({
    required this.id,
    required this.createdAt,
    required this.assets,
    this.status = UploadStatus.pending,
    this.attemptCount = 0,
    this.lastError,
  });

  final String id;
  final DateTime createdAt;
  final List<CapturedAsset> assets;
  final UploadStatus status;
  final int attemptCount;
  final String? lastError;

  int get uploadedCount => assets.where((asset) => asset.uploaded).length;
  double get progress => assets.isEmpty ? 0 : uploadedCount / assets.length;
  bool get isPending => status != UploadStatus.uploaded;
  bool get needsSync =>
      status == UploadStatus.pending || status == UploadStatus.uploading;

  UploadBatch copyWith({
    List<CapturedAsset>? assets,
    UploadStatus? status,
    int? attemptCount,
    Object? lastError = _unchanged,
  }) =>
      UploadBatch(
        id: id,
        createdAt: createdAt,
        assets: List.unmodifiable(assets ?? this.assets),
        status: status ?? this.status,
        attemptCount: attemptCount ?? this.attemptCount,
        lastError: identical(lastError, _unchanged)
            ? this.lastError
            : lastError as String?,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'assets': assets.map((asset) => asset.toJson()).toList(),
        'status': status.name,
        'attemptCount': attemptCount,
        'lastError': lastError,
      };

  factory UploadBatch.fromJson(Map<String, Object?> json) => UploadBatch(
        id: json['id']! as String,
        createdAt: DateTime.parse(json['createdAt']! as String),
        assets: List.unmodifiable(
          (json['assets']! as List<Object?>).map(
            (asset) => CapturedAsset.fromJson(
              (asset! as Map<Object?, Object?>).cast<String, Object?>(),
            ),
          ),
        ),
        status: UploadStatus.values.firstWhere(
          (status) => status.name == json['status'],
          orElse: () => UploadStatus.pending,
        ),
        attemptCount: json['attemptCount'] as int? ?? 0,
        lastError: json['lastError'] as String?,
      );
}
