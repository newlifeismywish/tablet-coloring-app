# Tablet Coloring App

Flutter MVP for a tablet coloring and doodling app.

## MVP scope

- Choose an image from built-in samples or device gallery
- Draw with brush strokes
- Erase user-drawn strokes without damaging the base image
- Save editable artwork locally
- Export the combined image to the device gallery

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
├── main.dart
├── app.dart
├── core/
├── features/
│   ├── artwork/
│   ├── canvas/
│   ├── export/
│   └── gallery/
└── shared/
```

## Run locally

```bash
flutter pub get
flutter run
```

## Notes

This repository contains the MVP implementation plan and Flutter source scaffold. Platform-specific generated folders can be regenerated with Flutter tooling if needed.
