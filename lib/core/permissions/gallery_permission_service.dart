import 'package:gal/gal.dart';
import 'package:permission_handler/permission_handler.dart';

class GalleryPermissionService {
  Future<bool> requestImportAccess() async {
    final photos = await Permission.photos.request();
    if (photos.isGranted || photos.isLimited) {
      return true;
    }

    final storage = await Permission.storage.request();
    return storage.isGranted || storage.isLimited;
  }

  Future<bool> requestExportAccess() async {
    final hasAccess = await Gal.hasAccess(toAlbum: true);
    if (hasAccess) {
      return true;
    }
    return Gal.requestAccess(toAlbum: true);
  }
}
