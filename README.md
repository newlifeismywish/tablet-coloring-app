# Tablet Coloring App

Flutter MVP for a tablet coloring and doodling app.

## MVP scope

- Choose an image from built-in samples or the device gallery
- Draw with finger or stylus using adjustable brush colors and sizes
- Erase only user-created strokes without damaging the original image
- Save editable artwork locally as metadata, stroke data, and preview images
- Reopen saved artwork and continue editing
- Export the merged base image and drawing layer to the device gallery

## Tech stack

- Flutter
- Riverpod for state management
- CustomPainter for drawing
- image_picker for device image import
- path_provider for local persistence
- gal for saving exported images to the gallery
- permission_handler for platform permissions

## Project structure

```text
lib/
+-- main.dart
+-- app.dart
+-- core/
|   +-- file_paths/
|   +-- permissions/
+-- features/
    +-- artwork/
    +-- canvas/
    +-- export/
    +-- gallery/
```

## Run locally

```bash
flutter pub get
flutter run
```

Build a debug APK:

```bash
flutter build apk --debug
```

## Data storage

Artwork is stored in the app documents directory under `artworks/`.
Each artwork folder contains:

- `base.*` original image copy
- `drawing.json` editable stroke data
- `preview.png` merged preview

The artwork index stores `id`, `title`, `baseImagePath`, `drawingDataPath`,
`previewImagePath`, `createdAt`, and `updatedAt`.
