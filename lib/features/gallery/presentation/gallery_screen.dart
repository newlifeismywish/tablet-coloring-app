import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../artwork/data/artwork_providers.dart';
import '../../artwork/domain/artwork.dart';
import '../../canvas/presentation/canvas_screen.dart';
import '../domain/built_in_sample.dart';

class GalleryScreen extends ConsumerWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artworks = ref.watch(artworksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tablet Coloring'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(artworksProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _GalleryActions(
                onSamplePressed: () => _createFromSample(context, ref),
                onImportPressed: () => _importImage(context, ref),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: artworks.when(
                  data: (items) => _ArtworkGrid(
                    artworks: items,
                    onTap: (artwork) => _openArtwork(context, ref, artwork),
                    onDelete: (artwork) => _deleteArtwork(context, ref, artwork),
                  ),
                  error: (error, stackTrace) => _LoadError(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(artworksProvider),
                  ),
                  loading: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createFromSample(BuildContext context, WidgetRef ref) async {
    final sample = await showModalBottomSheet<BuiltInSample>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _SamplePickerSheet(),
    );
    if (sample == null || !context.mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    try {
      final artwork =
          await ref.read(artworkRepositoryProvider).createFromSample(sample);
      ref.invalidate(artworksProvider);
      if (!context.mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CanvasScreen(initialArtwork: artwork),
        ),
      );
      ref.invalidate(artworksProvider);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not create sample: $error')),
      );
    }
  }

  Future<void> _importImage(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final allowed =
        await ref.read(galleryPermissionServiceProvider).requestImportAccess();
    if (!allowed) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Photo access was denied.')),
      );
      return;
    }

    final pickedImage = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (pickedImage == null || !context.mounted) {
      return;
    }

    try {
      final artwork =
          await ref.read(artworkRepositoryProvider).importGalleryImage(
                pickedImage,
              );
      ref.invalidate(artworksProvider);
      if (!context.mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CanvasScreen(initialArtwork: artwork),
        ),
      );
      ref.invalidate(artworksProvider);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not import image: $error')),
      );
    }
  }

  Future<void> _openArtwork(
    BuildContext context,
    WidgetRef ref,
    Artwork artwork,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CanvasScreen(initialArtwork: artwork),
      ),
    );
    ref.invalidate(artworksProvider);
  }

  Future<void> _deleteArtwork(
    BuildContext context,
    WidgetRef ref,
    Artwork artwork,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete artwork?'),
        content: Text('Remove "${artwork.title}" from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    await ref.read(artworkRepositoryProvider).deleteArtwork(artwork);
    ref.invalidate(artworksProvider);
  }
}

class _GalleryActions extends StatelessWidget {
  const _GalleryActions({
    required this.onSamplePressed,
    required this.onImportPressed,
  });

  final VoidCallback onSamplePressed;
  final VoidCallback onImportPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        FilledButton.icon(
          onPressed: onSamplePressed,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Sample'),
        ),
        OutlinedButton.icon(
          onPressed: onImportPressed,
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Gallery'),
        ),
      ],
    );
  }
}

class _ArtworkGrid extends StatelessWidget {
  const _ArtworkGrid({
    required this.artworks,
    required this.onTap,
    required this.onDelete,
  });

  final List<Artwork> artworks;
  final ValueChanged<Artwork> onTap;
  final ValueChanged<Artwork> onDelete;

  @override
  Widget build(BuildContext context) {
    if (artworks.isEmpty) {
      return const _EmptyGallery();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 1100
            ? 4
            : constraints.maxWidth >= 760
                ? 3
                : 2;
        return GridView.builder(
          itemCount: artworks.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 0.82,
          ),
          itemBuilder: (context, index) {
            final artwork = artworks[index];
            return _ArtworkCard(
              artwork: artwork,
              onTap: () => onTap(artwork),
              onDelete: () => onDelete(artwork),
            );
          },
        );
      },
    );
  }
}

class _ArtworkCard extends StatelessWidget {
  const _ArtworkCard({
    required this.artwork,
    required this.onTap,
    required this.onDelete,
  });

  final Artwork artwork;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Image.file(
                File(artwork.previewImagePath),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(Icons.broken_image_outlined, size: 40),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          artwork.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDate(artwork.updatedAt),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime value) {
    final local = value.toLocal();
    return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}';
  }
}

class _SamplePickerSheet extends StatelessWidget {
  const _SamplePickerSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Choose a sample',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              itemCount: builtInSamples.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.1,
              ),
              itemBuilder: (context, index) {
                final sample = builtInSamples[index];
                return Card(
                  color: Colors.white,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(sample),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(sample.icon, size: 40, color: sample.accent),
                        const SizedBox(height: 10),
                        Text(
                          sample.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyGallery extends StatelessWidget {
  const _EmptyGallery();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.brush_outlined,
            size: 72,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'No saved artwork',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 52),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
