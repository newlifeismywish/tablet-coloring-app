import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/drawing_image_renderer.dart';
import '../domain/stroke.dart';
import 'canvas_geometry.dart';

class DrawingBoard extends StatelessWidget {
  const DrawingBoard({
    required this.baseImage,
    required this.strokes,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
    super.key,
  });

  final ui.Image baseImage;
  final List<Stroke> strokes;
  final ValueChanged<StrokePoint> onStrokeStart;
  final ValueChanged<StrokePoint> onStrokeUpdate;
  final VoidCallback onStrokeEnd;

  @override
  Widget build(BuildContext context) {
    final imageSize = Size(
      baseImage.width.toDouble(),
      baseImage.height.toDouble(),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportSize = constraints.biggest;
        final imageRect = containedImageRect(
          viewportSize: viewportSize,
          imageSize: imageSize,
        );

        StrokePoint? toStrokePoint(Offset localPosition) {
          final imagePoint = viewportPointToImagePoint(
            point: localPosition,
            imageRect: imageRect,
            imageSize: imageSize,
          );
          if (imagePoint == null) {
            return null;
          }
          return StrokePoint.fromOffset(imagePoint);
        }

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            final point = toStrokePoint(event.localPosition);
            if (point != null) {
              onStrokeStart(point);
            }
          },
          onPointerMove: (event) {
            final point = toStrokePoint(event.localPosition);
            if (point != null) {
              onStrokeUpdate(point);
            }
          },
          onPointerUp: (_) => onStrokeEnd(),
          onPointerCancel: (_) => onStrokeEnd(),
          child: CustomPaint(
            painter: _DrawingBoardPainter(
              baseImage: baseImage,
              strokes: strokes,
              imageRect: imageRect,
            ),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _DrawingBoardPainter extends CustomPainter {
  const _DrawingBoardPainter({
    required this.baseImage,
    required this.strokes,
    required this.imageRect,
  });

  final ui.Image baseImage;
  final List<Stroke> strokes;
  final Rect imageRect;

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()..color = const Color(0xffe7ece8);
    canvas.drawRect(Offset.zero & size, backgroundPaint);

    final sourceRect = Rect.fromLTWH(
      0,
      0,
      baseImage.width.toDouble(),
      baseImage.height.toDouble(),
    );
    canvas.drawShadow(
      Path()..addRect(imageRect),
      const Color(0x2e000000),
      8,
      false,
    );
    canvas.drawImageRect(baseImage, sourceRect, imageRect, Paint());

    canvas.save();
    canvas.clipRect(imageRect);
    canvas.translate(imageRect.left, imageRect.top);
    canvas.scale(imageRect.width / baseImage.width);
    DrawingImageRenderer.paintDrawingLayer(canvas, sourceRect, strokes);
    canvas.restore();

    final borderPaint = Paint()
      ..color = const Color(0xff334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(imageRect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _DrawingBoardPainter oldDelegate) {
    return baseImage != oldDelegate.baseImage ||
        imageRect != oldDelegate.imageRect ||
        strokes != oldDelegate.strokes;
  }
}
