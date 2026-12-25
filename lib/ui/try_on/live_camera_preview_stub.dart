import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'live_camera_controller.dart';

class LiveCameraPreview extends StatelessWidget {
  const LiveCameraPreview({
    super.key,
    required this.onReady,
    required this.onError,
    required this.onBodyTracking,
    required this.onGarmentReady,
    required this.garmentBytes,
    required this.garmentMimeType,
    this.garmentCategory = 'top',
    this.controller,
  });

  final VoidCallback onReady;
  final ValueChanged<String> onError;
  final ValueChanged<bool> onBodyTracking;
  final ValueChanged<bool> onGarmentReady;
  final Uint8List? garmentBytes;
  final String garmentMimeType;
  final String garmentCategory;
  final LiveCameraController? controller;

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF171411),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Kamera live Try-On saat ini tersedia di web Chrome atau Edge.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
  }
}
