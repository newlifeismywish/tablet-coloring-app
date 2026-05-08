class Artwork {
  const Artwork({
    required this.id,
    required this.title,
    required this.baseImagePath,
    required this.drawingDataPath,
    required this.previewImagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String baseImagePath;
  final String drawingDataPath;
  final String previewImagePath;
  final DateTime createdAt;
  final DateTime updatedAt;

  Artwork copyWith({
    String? title,
    String? baseImagePath,
    String? drawingDataPath,
    String? previewImagePath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Artwork(
      id: id,
      title: title ?? this.title,
      baseImagePath: baseImagePath ?? this.baseImagePath,
      drawingDataPath: drawingDataPath ?? this.drawingDataPath,
      previewImagePath: previewImagePath ?? this.previewImagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Artwork.fromJson(Map<String, dynamic> json) {
    return Artwork(
      id: json['id'] as String,
      title: json['title'] as String,
      baseImagePath: json['baseImagePath'] as String,
      drawingDataPath: json['drawingDataPath'] as String,
      previewImagePath: json['previewImagePath'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'baseImagePath': baseImagePath,
      'drawingDataPath': drawingDataPath,
      'previewImagePath': previewImagePath,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
