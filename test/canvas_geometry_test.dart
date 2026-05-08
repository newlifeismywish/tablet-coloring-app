import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tablet_coloring_app/features/canvas/presentation/canvas_geometry.dart';

void main() {
  test('containedImageRect centers landscape images', () {
    final rect = containedImageRect(
      viewportSize: const Size(1000, 1000),
      imageSize: const Size(1600, 1200),
    );

    expect(rect.width, 1000);
    expect(rect.height, 750);
    expect(rect.left, 0);
    expect(rect.top, 125);
  });

  test('viewportPointToImagePoint maps into image coordinates', () {
    final imagePoint = viewportPointToImagePoint(
      point: const Offset(500, 500),
      imageRect: const Rect.fromLTWH(0, 125, 1000, 750),
      imageSize: const Size(1600, 1200),
    );

    expect(imagePoint, const Offset(800, 600));
  });
}
