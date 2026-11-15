import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/data/services/avatar_service.dart';

/// Converts the cropper's pan/zoom into a square crop in image pixels.
///
/// The image is laid out at `coverScale` (so it just covers the square
/// [viewport]) and then transformed by [transform]; the visible square maps
/// back to the source image through both.
AvatarCrop cropFromTransform({
  required Matrix4 transform,
  required double viewport,
  required double coverScale,
}) {
  final inverse = Matrix4.inverted(transform);
  final topLeft = MatrixUtils.transformPoint(inverse, Offset.zero);
  final zoom = transform.getMaxScaleOnAxis();
  return AvatarCrop(
    left: topLeft.dx / coverScale,
    top: topLeft.dy / coverScale,
    size: viewport / zoom / coverScale,
  );
}

/// Full-screen circular cropper (pinch to zoom, drag to position).
/// Pops with an [AvatarCrop], or null if cancelled.
class AvatarCropScreen extends StatefulWidget {
  const AvatarCropScreen({super.key, required this.bytes});

  final Uint8List bytes;

  @override
  State<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<AvatarCropScreen> {
  final _controller = TransformationController();
  Size? _imageSize;
  double? _viewport;
  String? _error;

  @override
  void initState() {
    super.initState();
    decodeImageFromList(widget.bytes).then((image) {
      if (!mounted) return;
      setState(() =>
          _imageSize = Size(image.width.toDouble(), image.height.toDouble()));
      image.dispose();
    }).catchError((Object _) {
      if (mounted) {
        setState(() => _error = 'That file isn\'t a supported image.');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _coverScale(Size image, double viewport) =>
      viewport / (image.width < image.height ? image.width : image.height);

  void _centerIfNeeded(Size image, double viewport) {
    if (_viewport == viewport) return;
    final firstLayout = _viewport == null;
    _viewport = viewport;
    final s = _coverScale(image, viewport);
    final centered = Matrix4.identity()
      ..translateByDouble(
        -(image.width * s - viewport) / 2,
        -(image.height * s - viewport) / 2,
        0,
        1,
      );
    // On later layouts (e.g. rotation) the viewer is mounted and listening,
    // so it can't be updated mid-build.
    if (firstLayout) {
      _controller.value = centered;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.value = centered;
      });
    }
  }

  void _done() {
    final image = _imageSize, viewport = _viewport;
    if (image == null || viewport == null) return;
    Navigator.pop(
      context,
      cropFromTransform(
        transform: _controller.value,
        viewport: viewport,
        coverScale: _coverScale(image, viewport),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Move and scale'),
        actions: [
          TextButton(
            key: const Key('avatar_crop_done'),
            onPressed: _imageSize == null ? null : _done,
            child: const Text(
              'Use photo',
              style:
                  TextStyle(color: AppTheme.lime, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _error != null
            ? Center(
                child:
                    Text(_error!, style: const TextStyle(color: Colors.white)))
            : _imageSize == null
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.lime))
                : LayoutBuilder(builder: (context, box) {
                    final viewport = (box.maxWidth < box.maxHeight * 0.8
                            ? box.maxWidth
                            : box.maxHeight * 0.8) -
                        32;
                    final image = _imageSize!;
                    _centerIfNeeded(image, viewport);
                    final s = _coverScale(image, viewport);
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: viewport,
                          child: Stack(
                            children: [
                              InteractiveViewer(
                                transformationController: _controller,
                                constrained: false,
                                boundaryMargin: EdgeInsets.zero,
                                minScale: 1,
                                maxScale: 6,
                                child: SizedBox(
                                  width: image.width * s,
                                  height: image.height * s,
                                  child: Image.memory(
                                    widget.bytes,
                                    fit: BoxFit.fill,
                                    gaplessPlayback: true,
                                  ),
                                ),
                              ),
                              const IgnorePointer(
                                child: CustomPaint(
                                  size: Size.infinite,
                                  painter: _CircleMaskPainter(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Pinch to zoom, drag to position',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    );
                  }),
      ),
    );
  }
}

/// Darkens everything outside the crop circle and outlines it.
class _CircleMaskPainter extends CustomPainter {
  const _CircleMaskPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final circle = Path()..addOval(rect.deflate(1));
    final mask =
        Path.combine(PathOperation.difference, Path()..addRect(rect), circle);
    canvas.drawPath(mask, Paint()..color = Colors.black.withValues(alpha: 0.6));
    canvas.drawPath(
      circle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
