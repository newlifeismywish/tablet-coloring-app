import 'dart:ui' as ui;

import '../../artwork/domain/artwork.dart';
import 'stroke.dart';

class CanvasDocument {
  const CanvasDocument({
    required this.artwork,
    required this.baseImage,
    required this.strokes,
  });

  final Artwork artwork;
  final ui.Image baseImage;
  final List<Stroke> strokes;
}
