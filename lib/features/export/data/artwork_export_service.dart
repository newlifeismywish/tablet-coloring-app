import 'dart:io';
import 'dart:ui' as ui;

import 'package:gal/gal.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/permissions/gallery_permission_service.dart';
import '../../artwork/domain/artwork.dart';
import '../../canvas/data/drawing_image_renderer.dart';
import '../../canvas/domain/stroke.dart';

enum ExportFailureReason {
  permissionDenied,
  galleryWriteFailed,
}

class ArtworkExportException implements Exception {
  const ArtworkExportException(this.reason, [this.cause]);

  final ExportFailureReason reason;
  final Object? cause;
}

class ArtworkExportService {
  ArtworkExportService(this._permissionService);

  final GalleryPermissionService _permissionService;

  Future<String> exportToGallery({
    required Artwork artwork,
    required List<Stroke> strokes,
  }) async {
    final allowed = await _permissionService.requestExportAccess();
    if (!allowed) {
      throw const ArtworkExportException(ExportFailureReason.permissionDenied);
    }

    ui.Image? baseImage;
    try {
      baseImage =
          await DrawingImageRenderer.decodeImageFile(artwork.baseImagePath);
      final bytes = await DrawingImageRenderer.renderCompositePng(
        baseImage: baseImage,
        strokes: strokes,
      );
      final outputFile = await _exportFile(artwork.id);
      await outputFile.writeAsBytes(bytes, flush: true);
      await Gal.putImage(outputFile.path, album: 'Tablet Coloring');
      return outputFile.path;
    } on GalException catch (error) {
      if (error.type == GalExceptionType.accessDenied) {
        throw ArtworkExportException(
          ExportFailureReason.permissionDenied,
          error,
        );
      }
      throw ArtworkExportException(
        ExportFailureReason.galleryWriteFailed,
        error,
      );
    } catch (error) {
      throw ArtworkExportException(
        ExportFailureReason.galleryWriteFailed,
        error,
      );
    } finally {
      baseImage?.dispose();
    }
  }

  Future<File> _exportFile(String artworkId) async {
    final directory = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return File(p.join(directory.path, 'artwork-$artworkId-$timestamp.png'));
  }
}
