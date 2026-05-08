import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../domain/stroke.dart';

class DrawingImageRenderer {
  const DrawingImageRenderer._();

  static Future<ui.Image> decodeImageFile(String path) async {
    final bytes = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  static Future<Uint8List> renderCompositePng({
    required ui.Image baseImage,
    required List<Stroke> strokes,
    int? maxDimension,
  }) async {
    final sourceSize = Size(
      baseImage.width.toDouble(),
      baseImage.height.toDouble(),
    );
    final targetSize = _scaledSize(sourceSize, maxDimension);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final targetRect = Offset.zero & targetSize;
    final sourceRect = Offset.zero & sourceSize;

    canvas.drawColor(Colors.white, BlendMode.src);
    canvas.drawImageRect(baseImage, sourceRect, targetRect, Paint());

    canvas.save();
    canvas.scale(targetSize.width / sourceSize.width);
    paintDrawingLayer(canvas, sourceRect, strokes);
    canvas.restore();

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      targetSize.width.round(),
      targetSize.height.round(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();

    if (byteData == null) {
      throw StateError('Unable to encode artwork image.');
    }
    return byteData.buffer.asUint8List();
  }

  static void paintDrawingLayer(
    Canvas canvas,
    Rect imageBounds,
    Iterable<Stroke> strokes,
  ) {
    canvas.saveLayer(imageBounds, Paint());
    for (final stroke in strokes) {
      _paintStroke(canvas, stroke);
    }
    canvas.restore();
  }

  static void _paintStroke(Canvas canvas, Stroke stroke) {
    if (stroke.points.isEmpty) {
      return;
    }

    final blendMode =
        stroke.tool == DrawingTool.eraser ? BlendMode.clear : BlendMode.srcOver;
    final color =
        stroke.tool == DrawingTool.eraser ? Colors.transparent : stroke.color;

    if (stroke.points.length == 1) {
      final paint = Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.fill
        ..blendMode = blendMode
        ..color = color;
      canvas.drawCircle(stroke.points.first.offset, stroke.width / 2, paint);
      return;
    }

    final path = Path()..moveTo(stroke.points.first.x, stroke.points.first.y);
    for (final point in stroke.points.skip(1)) {
      path.lineTo(point.x, point.y);
    }

    final paint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = stroke.width
      ..blendMode = blendMode
      ..color = color;
    canvas.drawPath(path, paint);
  }

  static Size _scaledSize(Size original, int? maxDimension) {
    if (maxDimension == null) {
      return original;
    }
    final longestSide = original.longestSide;
    if (longestSide <= maxDimension) {
      return original;
    }
    final scale = maxDimension / longestSide;
    return Size(original.width * scale, original.height * scale);
  }
}
