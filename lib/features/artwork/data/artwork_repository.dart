import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/file_paths/app_file_paths.dart';
import '../../canvas/data/drawing_image_renderer.dart';
import '../../canvas/domain/canvas_document.dart';
import '../../canvas/domain/stroke.dart';
import '../../gallery/domain/built_in_sample.dart';
import '../domain/artwork.dart';

class ArtworkRepository {
  ArtworkRepository(this._filePaths);

  final AppFilePaths _filePaths;
  final Uuid _uuid = const Uuid();

  Future<List<Artwork>> loadArtworks() async {
    final indexFile = await _filePaths.artworkIndexFile();
    if (!indexFile.existsSync()) {
      return <Artwork>[];
    }

    final content = await indexFile.readAsString();
    if (content.trim().isEmpty) {
      return <Artwork>[];
    }

    final decoded = jsonDecode(content) as Map<String, dynamic>;
    final artworksJson = decoded['artworks'] as List<dynamic>? ?? <dynamic>[];
    final artworks = artworksJson
        .map((json) => Artwork.fromJson(json as Map<String, dynamic>))
        .where((artwork) => File(artwork.previewImagePath).existsSync())
        .toList();
    artworks.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return artworks;
  }

  Future<Artwork> createFromSample(BuiltInSample sample) async {
    final now = DateTime.now();
    final artwork = await _newArtwork(
      title: sample.title,
      createdAt: now,
      updatedAt: now,
    );

    await _generateSampleImage(sample, artwork.baseImagePath);
    await _writeDrawingData(artwork.drawingDataPath, const <Stroke>[]);
    await _writePreview(artwork, const <Stroke>[]);
    await _upsertArtwork(artwork);
    return artwork;
  }

  Future<Artwork> importGalleryImage(XFile image) async {
    final now = DateTime.now();
    final title = _titleFromPickedImage(image);
    final artwork = await _newArtwork(
      title: title,
      createdAt: now,
      updatedAt: now,
      extension: _safeImageExtension(image.path),
    );

    await File(image.path).copy(artwork.baseImagePath);
    await _writeDrawingData(artwork.drawingDataPath, const <Stroke>[]);
    await _writePreview(artwork, const <Stroke>[]);
    await _upsertArtwork(artwork);
    return artwork;
  }

  Future<CanvasDocument> loadCanvasDocument(Artwork artwork) async {
    final baseImage =
        await DrawingImageRenderer.decodeImageFile(artwork.baseImagePath);
    final strokes = await loadStrokes(artwork);
    return CanvasDocument(
      artwork: artwork,
      baseImage: baseImage,
      strokes: strokes,
    );
  }

  Future<List<Stroke>> loadStrokes(Artwork artwork) async {
    final drawingFile = File(artwork.drawingDataPath);
    if (!drawingFile.existsSync()) {
      return <Stroke>[];
    }

    final content = await drawingFile.readAsString();
    if (content.trim().isEmpty) {
      return <Stroke>[];
    }

    final decoded = jsonDecode(content) as Map<String, dynamic>;
    final strokesJson = decoded['strokes'] as List<dynamic>? ?? <dynamic>[];
    return strokesJson
        .map((json) => Stroke.fromJson(json as Map<String, dynamic>))
        .toList(growable: true);
  }

  Future<Artwork> saveDrawing(Artwork artwork, List<Stroke> strokes) async {
    final updatedArtwork = artwork.copyWith(updatedAt: DateTime.now());
    await _writeDrawingData(updatedArtwork.drawingDataPath, strokes);
    await _writePreview(updatedArtwork, strokes);
    await _upsertArtwork(updatedArtwork);
    return updatedArtwork;
  }

  Future<void> deleteArtwork(Artwork artwork) async {
    final artworks = await loadArtworks();
    await _writeIndex(
      artworks.where((current) => current.id != artwork.id).toList(),
    );

    final directory = Directory(p.dirname(artwork.baseImagePath));
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  }

  Future<Artwork> _newArtwork({
    required String title,
    required DateTime createdAt,
    required DateTime updatedAt,
    String extension = '.png',
  }) async {
    final id = _uuid.v4();
    final directory = await _filePaths.artworkDirectory(id);
    return Artwork(
      id: id,
      title: title,
      baseImagePath: p.join(directory.path, 'base$extension'),
      drawingDataPath: p.join(directory.path, 'drawing.json'),
      previewImagePath: p.join(directory.path, 'preview.png'),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Future<void> _upsertArtwork(Artwork artwork) async {
    final artworks = await loadArtworks();
    final index = artworks.indexWhere((current) => current.id == artwork.id);
    if (index == -1) {
      artworks.add(artwork);
    } else {
      artworks[index] = artwork;
    }
    await _writeIndex(artworks);
  }

  Future<void> _writeIndex(List<Artwork> artworks) async {
    artworks.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final indexFile = await _filePaths.artworkIndexFile();
    const encoder = JsonEncoder.withIndent('  ');
    await indexFile.writeAsString(
      encoder.convert(<String, dynamic>{
        'version': 1,
        'artworks': artworks.map((artwork) => artwork.toJson()).toList(),
      }),
    );
  }

  Future<void> _writeDrawingData(String path, List<Stroke> strokes) async {
    const encoder = JsonEncoder.withIndent('  ');
    await File(path).writeAsString(
      encoder.convert(<String, dynamic>{
        'version': 1,
        'strokes': strokes.map((stroke) => stroke.toJson()).toList(),
      }),
    );
  }

  Future<void> _writePreview(Artwork artwork, List<Stroke> strokes) async {
    final baseImage =
        await DrawingImageRenderer.decodeImageFile(artwork.baseImagePath);
    try {
      final previewBytes = await DrawingImageRenderer.renderCompositePng(
        baseImage: baseImage,
        strokes: strokes,
        maxDimension: 720,
      );
      await File(artwork.previewImagePath).writeAsBytes(previewBytes);
    } finally {
      baseImage.dispose();
    }
  }

  Future<void> _generateSampleImage(
    BuiltInSample sample,
    String outputPath,
  ) async {
    const size = Size(1600, 1200);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawColor(Colors.white, BlendMode.src);
    _drawSampleFrame(canvas, size);

    switch (sample.id) {
      case 'rocket':
        _drawRocketSample(canvas, size);
        break;
      case 'patterns':
        _drawPatternSample(canvas, size);
        break;
      default:
        _drawGardenSample(canvas, size);
        break;
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      size.width.round(),
      size.height.round(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();

    if (byteData == null) {
      throw StateError('Unable to encode sample image.');
    }
    await File(outputPath).writeAsBytes(byteData.buffer.asUint8List());
  }

  void _drawSampleFrame(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xff111827)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(80, 80, size.width - 160, size.height - 160),
        const Radius.circular(36),
      ),
      paint,
    );
  }

  void _drawGardenSample(Canvas canvas, Size size) {
    final paint = _outlinePaint(12);
    canvas.drawLine(const Offset(220, 930), const Offset(1380, 930), paint);

    for (final center in const <Offset>[
      Offset(430, 430),
      Offset(800, 360),
      Offset(1160, 470),
    ]) {
      canvas.drawLine(center.translate(0, 150), center.translate(0, 470), paint);
      for (var i = 0; i < 8; i++) {
        final angle = i * 0.785398;
        final petalCenter = Offset(
          center.dx + 92 * math.cos(angle),
          center.dy + 92 * math.sin(angle),
        );
        canvas.drawOval(
          Rect.fromCenter(center: petalCenter, width: 120, height: 72),
          paint,
        );
      }
      canvas.drawCircle(center, 58, paint);
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(-90, 290),
          width: 160,
          height: 80,
        ),
        paint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(95, 360),
          width: 150,
          height: 78,
        ),
        paint,
      );
    }

    final sunPaint = _outlinePaint(9);
    canvas.drawCircle(const Offset(1320, 250), 82, sunPaint);
    for (var i = 0; i < 12; i++) {
      final angle = i * 0.523599;
      canvas.drawLine(
        Offset(1320 + 110 * math.cos(angle), 250 + 110 * math.sin(angle)),
        Offset(1320 + 150 * math.cos(angle), 250 + 150 * math.sin(angle)),
        sunPaint,
      );
    }
  }

  void _drawRocketSample(Canvas canvas, Size size) {
    final paint = _outlinePaint(12);
    final body = Path()
      ..moveTo(800, 170)
      ..cubicTo(1010, 330, 1040, 620, 920, 830)
      ..lineTo(680, 830)
      ..cubicTo(560, 620, 590, 330, 800, 170)
      ..close();
    canvas.drawPath(body, paint);
    canvas.drawCircle(const Offset(800, 450), 78, paint);
    canvas.drawLine(const Offset(680, 610), const Offset(920, 610), paint);

    final leftFin = Path()
      ..moveTo(680, 760)
      ..lineTo(500, 930)
      ..lineTo(705, 880)
      ..close();
    final rightFin = Path()
      ..moveTo(920, 760)
      ..lineTo(1100, 930)
      ..lineTo(895, 880)
      ..close();
    canvas.drawPath(leftFin, paint);
    canvas.drawPath(rightFin, paint);

    final flame = Path()
      ..moveTo(735, 830)
      ..cubicTo(660, 940, 780, 1030, 800, 1090)
      ..cubicTo(820, 1030, 940, 940, 865, 830)
      ..close();
    canvas.drawPath(flame, paint);

    for (final point in const <Offset>[
      Offset(340, 260),
      Offset(1230, 330),
      Offset(1200, 760),
      Offset(390, 740),
    ]) {
      _drawStar(canvas, point, 56, paint);
    }
  }

  void _drawPatternSample(Canvas canvas, Size size) {
    final paint = _outlinePaint(9);
    final center = Offset(size.width / 2, size.height / 2);
    for (final radius in const <double>[120, 220, 320, 420]) {
      canvas.drawCircle(center, radius, paint);
    }

    for (var i = 0; i < 16; i++) {
      final angle = i * 0.392699;
      canvas.drawLine(
        center,
        Offset(
          center.dx + 440 * math.cos(angle),
          center.dy + 440 * math.sin(angle),
        ),
        paint,
      );
    }

    for (var i = 0; i < 8; i++) {
      final angle = i * 0.785398;
      final point = Offset(
        center.dx + 280 * math.cos(angle),
        center.dy + 280 * math.sin(angle),
      );
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 130, height: 86),
          const Radius.circular(18),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final currentRadius = i.isEven ? radius : radius * 0.42;
      final angle = -1.5708 + i * 0.628319;
      final point = Offset(
        center.dx + currentRadius * math.cos(angle),
        center.dy + currentRadius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  Paint _outlinePaint(double width) {
    return Paint()
      ..color = const Color(0xff111827)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
  }

  String _titleFromPickedImage(XFile image) {
    final name = image.name.isNotEmpty ? image.name : p.basename(image.path);
    final title = p.basenameWithoutExtension(name).trim();
    return title.isEmpty ? 'Imported artwork' : title;
  }

  String _safeImageExtension(String path) {
    final extension = p.extension(path).toLowerCase();
    return switch (extension) {
      '.jpg' || '.jpeg' || '.png' || '.webp' || '.heic' => extension,
      _ => '.png',
    };
  }
}
