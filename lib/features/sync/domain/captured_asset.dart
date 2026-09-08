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
