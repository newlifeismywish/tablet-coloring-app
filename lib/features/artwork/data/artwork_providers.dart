import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/file_paths/app_file_paths.dart';
import '../../../core/permissions/gallery_permission_service.dart';
import 'artwork_repository.dart';

final appFilePathsProvider = Provider<AppFilePaths>((ref) {
  return AppFilePaths();
});

final galleryPermissionServiceProvider = Provider<GalleryPermissionService>(
  (ref) => GalleryPermissionService(),
);

final artworkRepositoryProvider = Provider<ArtworkRepository>((ref) {
  return ArtworkRepository(ref.watch(appFilePathsProvider));
});

final artworksProvider = FutureProvider((ref) async {
  return ref.watch(artworkRepositoryProvider).loadArtworks();
});
