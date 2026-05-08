import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AppFilePaths {
  Future<Directory> artworksDirectory() async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(root.path, 'artworks'));
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<File> artworkIndexFile() async {
    final directory = await artworksDirectory();
    return File(p.join(directory.path, 'artworks.json'));
  }

  Future<Directory> artworkDirectory(String artworkId) async {
    final directory = await artworksDirectory();
    final artworkDirectory = Directory(p.join(directory.path, artworkId));
    if (!artworkDirectory.existsSync()) {
      await artworkDirectory.create(recursive: true);
    }
    return artworkDirectory;
  }
}
