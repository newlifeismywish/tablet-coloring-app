import 'dart:math' as math;
import 'dart:ui';

Rect containedImageRect({
  required Size viewportSize,
  required Size imageSize,
}) {
  final scale = math.min(
    viewportSize.width / imageSize.width,
    viewportSize.height / imageSize.height,
  );
  final width = imageSize.width * scale;
  final height = imageSize.height * scale;
  return Rect.fromLTWH(
    (viewportSize.width - width) / 2,
    (viewportSize.height - height) / 2,
    width,
    height,
  );
}

Offset? viewportPointToImagePoint({
  required Offset point,
  required Rect imageRect,
  required Size imageSize,
}) {
  if (!imageRect.contains(point)) {
    return null;
  }
  final scaleX = imageSize.width / imageRect.width;
  final scaleY = imageSize.height / imageRect.height;
  return Offset(
    (point.dx - imageRect.left) * scaleX,
    (point.dy - imageRect.top) * scaleY,
  );
}
