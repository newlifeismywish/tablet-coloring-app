import 'dart:ui';

enum DrawingTool {
  brush,
  eraser;

  String get storageValue => switch (this) {
        DrawingTool.brush => 'brush',
        DrawingTool.eraser => 'eraser',
      };

  static DrawingTool fromStorageValue(String value) {
    return switch (value) {
      'eraser' => DrawingTool.eraser,
      _ => DrawingTool.brush,
    };
  }
}

class StrokePoint {
  const StrokePoint({
    required this.x,
    required this.y,
  });

  final double x;
  final double y;

  Offset get offset => Offset(x, y);

  factory StrokePoint.fromOffset(Offset offset) {
    return StrokePoint(x: offset.dx, y: offset.dy);
  }

  factory StrokePoint.fromJson(Map<String, dynamic> json) {
    return StrokePoint(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'x': x,
      'y': y,
    };
  }
}

class Stroke {
  const Stroke({
    required this.points,
    required this.colorValue,
    required this.width,
    required this.tool,
  });

  final List<StrokePoint> points;
  final int colorValue;
  final double width;
  final DrawingTool tool;

  Color get color => Color(colorValue);

  Stroke copyWith({
    List<StrokePoint>? points,
    int? colorValue,
    double? width,
    DrawingTool? tool,
  }) {
    return Stroke(
      points: points ?? this.points,
      colorValue: colorValue ?? this.colorValue,
      width: width ?? this.width,
      tool: tool ?? this.tool,
    );
  }

  factory Stroke.fromJson(Map<String, dynamic> json) {
    final pointsJson = json['points'] as List<dynamic>? ?? <dynamic>[];
    return Stroke(
      points: pointsJson
          .map((point) => StrokePoint.fromJson(point as Map<String, dynamic>))
          .toList(growable: false),
      colorValue: json['color'] as int? ?? 0xff111827,
      width: (json['width'] as num? ?? 10).toDouble(),
      tool: DrawingTool.fromStorageValue(json['tool'] as String? ?? 'brush'),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'points': points.map((point) => point.toJson()).toList(growable: false),
      'color': colorValue,
      'width': width,
      'tool': tool.storageValue,
    };
  }
}
