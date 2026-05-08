import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artwork/data/artwork_providers.dart';
import 'artwork_export_service.dart';

final artworkExportServiceProvider = Provider<ArtworkExportService>((ref) {
  return ArtworkExportService(ref.watch(galleryPermissionServiceProvider));
});
