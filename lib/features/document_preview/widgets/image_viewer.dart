import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Image with pinch zoom AND on-screen zoom in / zoom out / rotate / reset
/// buttons (US-13).
class ImageViewer extends StatefulWidget {
  const ImageViewer({super.key, required this.bytes});

  final Uint8List bytes;

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  final TransformationController _controller = TransformationController();
  int _quarterTurns = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _zoom(double factor) {
    final matrix = _controller.value.clone();
    matrix.scaleByDouble(factor, factor, 1.0, 1.0);
    _controller.value = matrix;
  }

  void _reset() {
    _controller.value = Matrix4.identity();
    setState(() => _quarterTurns = 0);
  }

  Widget _button(String tooltip, IconData icon, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: IconButton.filled(
        tooltip: tooltip,
        iconSize: 28,
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            transformationController: _controller,
            minScale: 0.5,
            maxScale: 8,
            child: Center(
              child: RotatedBox(
                quarterTurns: _quarterTurns,
                child: Image.memory(widget.bytes, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _button('Zoom out', Icons.zoom_out, () => _zoom(0.8)),
              _button('Zoom in', Icons.zoom_in, () => _zoom(1.25)),
              _button(
                'Rotate',
                Icons.rotate_right,
                () => setState(() => _quarterTurns = (_quarterTurns + 1) % 4),
              ),
              _button('Reset', Icons.restart_alt, _reset),
            ],
          ),
        ),
      ],
    );
  }
}
