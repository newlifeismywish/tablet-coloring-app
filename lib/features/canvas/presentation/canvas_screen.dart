import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artwork/data/artwork_providers.dart';
import '../../artwork/domain/artwork.dart';
import '../../export/data/artwork_export_service.dart';
import '../../export/data/export_providers.dart';
import '../domain/stroke.dart';
import 'drawing_board.dart';

class CanvasScreen extends ConsumerStatefulWidget {
  const CanvasScreen({
    required this.initialArtwork,
    super.key,
  });

  final Artwork initialArtwork;

  @override
  ConsumerState<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends ConsumerState<CanvasScreen> {
  static const _palette = <int>[
    0xff111827,
    0xffdc2626,
    0xfff97316,
    0xfffacc15,
    0xff16a34a,
    0xff0891b2,
    0xff2563eb,
    0xff9333ea,
    0xffec4899,
    0xffffffff,
  ];

  Artwork? _artwork;
  ui.Image? _baseImage;
  List<Stroke> _strokes = <Stroke>[];
  Object? _loadError;
  bool _loading = true;
  bool _dirty = false;
  bool _saving = false;
  bool _exporting = false;
  DrawingTool _tool = DrawingTool.brush;
  int _selectedColorValue = 0xffdc2626;
  double _brushWidth = 18;
  double _eraserWidth = 44;

  @override
  void initState() {
    super.initState();
    _artwork = widget.initialArtwork;
    _loadDocument();
  }

  @override
  void dispose() {
    _baseImage?.dispose();
    super.dispose();
  }

  Future<void> _loadDocument() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final document = await ref
          .read(artworkRepositoryProvider)
          .loadCanvasDocument(widget.initialArtwork);
      if (!mounted) {
        document.baseImage.dispose();
        return;
      }

      _baseImage?.dispose();
      setState(() {
        _artwork = document.artwork;
        _baseImage = document.baseImage;
        _strokes = List<Stroke>.of(document.strokes);
        _dirty = false;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        final shouldLeave = await _confirmLeave();
        if (shouldLeave && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_artwork?.title ?? 'Artwork'),
          actions: [
            IconButton(
              tooltip: 'Save',
              onPressed: _saving || _loading ? null : () => _save(),
              icon: _saving
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.save_outlined),
            ),
            IconButton(
              tooltip: 'Export',
              onPressed: _exporting || _loading ? null : _export,
              icon: _exporting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.ios_share_outlined),
            ),
          ],
        ),
        body: SafeArea(child: _buildBody(context)),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final loadError = _loadError;
    if (loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56),
            const SizedBox(height: 12),
            Text(
              loadError.toString(),
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _loadDocument,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final baseImage = _baseImage;
    if (baseImage == null) {
      return const Center(child: Text('Image is unavailable.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final board = Expanded(
          child: DrawingBoard(
            baseImage: baseImage,
            strokes: _strokes,
            onStrokeStart: _startStroke,
            onStrokeUpdate: _updateStroke,
            onStrokeEnd: _endStroke,
          ),
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 300,
                child: _CanvasToolbar(
                  vertical: true,
                  tool: _tool,
                  selectedColorValue: _selectedColorValue,
                  palette: _palette,
                  brushWidth: _brushWidth,
                  eraserWidth: _eraserWidth,
                  canUndo: _strokes.isNotEmpty,
                  onToolChanged: _setTool,
                  onColorChanged: _setColor,
                  onBrushWidthChanged: (value) =>
                      setState(() => _brushWidth = value),
                  onEraserWidthChanged: (value) =>
                      setState(() => _eraserWidth = value),
                  onUndo: _undo,
                  onClear: _clearDrawing,
                ),
              ),
              board,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            board,
            _CanvasToolbar(
              vertical: false,
              tool: _tool,
              selectedColorValue: _selectedColorValue,
              palette: _palette,
              brushWidth: _brushWidth,
              eraserWidth: _eraserWidth,
              canUndo: _strokes.isNotEmpty,
              onToolChanged: _setTool,
              onColorChanged: _setColor,
              onBrushWidthChanged: (value) => setState(() => _brushWidth = value),
              onEraserWidthChanged: (value) =>
                  setState(() => _eraserWidth = value),
              onUndo: _undo,
              onClear: _clearDrawing,
            ),
          ],
        );
      },
    );
  }

  Future<bool> _confirmLeave() async {
    if (!_dirty || _saving) {
      return true;
    }

    final action = await showDialog<_LeaveAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save changes?'),
        content: const Text('Your strokes are not saved yet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(_LeaveAction.cancel),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_LeaveAction.discard),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_LeaveAction.save),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    switch (action) {
      case _LeaveAction.save:
        return _save(showMessage: false);
      case _LeaveAction.discard:
        return true;
      case _LeaveAction.cancel:
      case null:
        return false;
    }
  }

  void _startStroke(StrokePoint point) {
    final stroke = Stroke(
      points: <StrokePoint>[point],
      colorValue: _tool == DrawingTool.brush ? _selectedColorValue : 0x00000000,
      width: _tool == DrawingTool.brush ? _brushWidth : _eraserWidth,
      tool: _tool,
    );
    setState(() {
      _strokes = <Stroke>[..._strokes, stroke];
      _dirty = true;
    });
  }

  void _updateStroke(StrokePoint point) {
    if (_strokes.isEmpty) {
      return;
    }

    final lastStroke = _strokes.last;
    final lastPoint = lastStroke.points.last;
    if ((lastPoint.offset - point.offset).distance < 1.25) {
      return;
    }

    setState(() {
      _strokes = <Stroke>[
        ..._strokes.take(_strokes.length - 1),
        lastStroke.copyWith(
          points: <StrokePoint>[...lastStroke.points, point],
        ),
      ];
    });
  }

  void _endStroke() {}

  void _undo() {
    if (_strokes.isEmpty) {
      return;
    }
    setState(() {
      _strokes = _strokes.take(_strokes.length - 1).toList(growable: true);
      _dirty = true;
    });
  }

  Future<void> _clearDrawing() async {
    if (_strokes.isEmpty) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear drawing?'),
        content: const Text('Remove all user strokes from this artwork.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    setState(() {
      _strokes = <Stroke>[];
      _dirty = true;
    });
  }

  Future<bool> _save({bool showMessage = true}) async {
    final artwork = _artwork;
    if (artwork == null || _saving) {
      return false;
    }

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final savedArtwork =
          await ref.read(artworkRepositoryProvider).saveDrawing(
                artwork,
                _strokes,
              );
      ref.invalidate(artworksProvider);
      if (!mounted) {
        return true;
      }
      setState(() {
        _artwork = savedArtwork;
        _dirty = false;
      });
      if (showMessage) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Artwork saved.')),
        );
      }
      return true;
    } catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Could not save artwork: $error')),
        );
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _export() async {
    if (_dirty) {
      final saved = await _save(showMessage: false);
      if (!saved) {
        return;
      }
    }

    final artwork = _artwork;
    if (artwork == null || _exporting) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    try {
      await ref.read(artworkExportServiceProvider).exportToGallery(
            artwork: artwork,
            strokes: _strokes,
          );
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Exported to gallery.')),
      );
    } on ArtworkExportException catch (error) {
      if (!mounted) {
        return;
      }
      final message = switch (error.reason) {
        ExportFailureReason.permissionDenied =>
          'Gallery permission was denied.',
        ExportFailureReason.galleryWriteFailed =>
          'Could not export this artwork.',
      };
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  void _setTool(DrawingTool tool) {
    setState(() => _tool = tool);
  }

  void _setColor(int colorValue) {
    setState(() {
      _selectedColorValue = colorValue;
      _tool = DrawingTool.brush;
    });
  }
}

enum _LeaveAction {
  save,
  discard,
  cancel,
}

class _CanvasToolbar extends StatelessWidget {
  const _CanvasToolbar({
    required this.vertical,
    required this.tool,
    required this.selectedColorValue,
    required this.palette,
    required this.brushWidth,
    required this.eraserWidth,
    required this.canUndo,
    required this.onToolChanged,
    required this.onColorChanged,
    required this.onBrushWidthChanged,
    required this.onEraserWidthChanged,
    required this.onUndo,
    required this.onClear,
  });

  final bool vertical;
  final DrawingTool tool;
  final int selectedColorValue;
  final List<int> palette;
  final double brushWidth;
  final double eraserWidth;
  final bool canUndo;
  final ValueChanged<DrawingTool> onToolChanged;
  final ValueChanged<int> onColorChanged;
  final ValueChanged<double> onBrushWidthChanged;
  final ValueChanged<double> onEraserWidthChanged;
  final VoidCallback onUndo;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final controls = <Widget>[
      SegmentedButton<DrawingTool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(
            value: DrawingTool.brush,
            icon: Icon(Icons.brush_outlined),
            label: Text('Brush'),
          ),
          ButtonSegment(
            value: DrawingTool.eraser,
            icon: Icon(Icons.backspace_outlined),
            label: Text('Eraser'),
          ),
        ],
        selected: <DrawingTool>{tool},
        onSelectionChanged: (selection) => onToolChanged(selection.first),
      ),
      _ColorPalette(
        selectedColorValue: selectedColorValue,
        palette: palette,
        onColorChanged: onColorChanged,
      ),
      _WidthControl(
        label: tool == DrawingTool.brush ? 'Brush size' : 'Eraser size',
        value: tool == DrawingTool.brush ? brushWidth : eraserWidth,
        min: tool == DrawingTool.brush ? 4 : 12,
        max: tool == DrawingTool.brush ? 56 : 96,
        onChanged: tool == DrawingTool.brush
            ? onBrushWidthChanged
            : onEraserWidthChanged,
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          Tooltip(
            message: 'Undo',
            child: IconButton.outlined(
              onPressed: canUndo ? onUndo : null,
              icon: const Icon(Icons.undo),
            ),
          ),
          Tooltip(
            message: 'Clear',
            child: IconButton.outlined(
              onPressed: canUndo ? onClear : null,
              icon: const Icon(Icons.clear_all),
            ),
          ),
        ],
      ),
    ];

    if (vertical) {
      return Material(
        color: Theme.of(context).colorScheme.surface,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final control in controls) ...[
                control,
                const SizedBox(height: 18),
              ],
            ],
          ),
        ),
      );
    }

    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            for (final control in controls) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: control,
              ),
              const SizedBox(width: 16),
            ],
          ],
        ),
      ),
    );
  }
}

class _ColorPalette extends StatelessWidget {
  const _ColorPalette({
    required this.selectedColorValue,
    required this.palette,
    required this.onColorChanged,
  });

  final int selectedColorValue;
  final List<int> palette;
  final ValueChanged<int> onColorChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final colorValue in palette)
          Tooltip(
            message: colorValue == 0xffffffff ? 'White' : 'Color',
            child: InkWell(
              onTap: () => onColorChanged(colorValue),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Color(colorValue),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selectedColorValue == colorValue
                        ? Theme.of(context).colorScheme.primary
                        : const Color(0xffcbd5e1),
                    width: selectedColorValue == colorValue ? 4 : 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _WidthControl extends StatelessWidget {
  const _WidthControl({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label ${value.round()}',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: (max - min).round(),
            label: value.round().toString(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
