import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

const _bgCream = Color(0xFFFFF9F5);
const _inkDark = Color(0xFF292522);
const _accentOrange = Color(0xFFC05621);

/// Landmark bahu & pinggul ternormalisasi (0.0 - 1.0).
class LiveArTorsoLandmarks {
  const LiveArTorsoLandmarks({
    required this.leftShoulder,
    required this.rightShoulder,
    required this.leftHip,
    required this.rightHip,
  });

  final Offset leftShoulder;
  final Offset rightShoulder;
  final Offset leftHip;
  final Offset rightHip;

  /// Posisi default untuk kamera jarak dekat/menengah (kerah tepat di bawah leher).
  static const fallback = LiveArTorsoLandmarks(
    leftShoulder: Offset(0.20, 0.42),
    rightShoulder: Offset(0.80, 0.42),
    leftHip: Offset(0.22, 0.98),
    rightHip: Offset(0.78, 0.98),
  );

  static LiveArTorsoLandmarks lerp(
    LiveArTorsoLandmarks a,
    LiveArTorsoLandmarks b,
    double t,
  ) {
    return LiveArTorsoLandmarks(
      leftShoulder: Offset.lerp(a.leftShoulder, b.leftShoulder, t)!,
      rightShoulder: Offset.lerp(a.rightShoulder, b.rightShoulder, t)!,
      leftHip: Offset.lerp(a.leftHip, b.leftHip, t)!,
      rightHip: Offset.lerp(a.rightHip, b.rightHip, t)!,
    );
  }
}

class VirtualTryOnLiveArScreen extends StatefulWidget {
  const VirtualTryOnLiveArScreen({super.key});

  @override
  State<VirtualTryOnLiveArScreen> createState() =>
      _VirtualTryOnLiveArScreenState();
}

class _VirtualTryOnLiveArScreenState extends State<VirtualTryOnLiveArScreen> {
  final ImagePicker _picker = ImagePicker();
  CameraController? _cameraController;
  bool _cameraReady = false;

  Uint8List? _garmentBytes;
  String _garmentName = 'scaled_Tes.jpg';
  ui.Image? _processedGarment;

  LiveArTorsoLandmarks _smoothedLandmarks = LiveArTorsoLandmarks.fallback;

  @override
  void initState() {
    super.initState();
    _initFrontCamera();
  }

  Future<void> _initFrontCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _cameraReady = true;
      });
    } catch (_) {
      // Kamera tidak tersedia atau izin ditolak.
    }
  }

  /// Menghapus latar belakang putih/polos secara otomatis agar tidak membentuk kotak solid.
  Future<ui.Image> _removeWhiteBackground(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final src = frame.image;

    final byteData = await src.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) return src;

    final pixels = byteData.buffer.asUint8List();
    for (int i = 0; i < pixels.length; i += 4) {
      final r = pixels[i];
      final g = pixels[i + 1];
      final b = pixels[i + 2];
      final a = pixels[i + 3];
      if (a == 0) continue;

      final maxC = math.max(r, math.max(g, b));
      final minC = math.min(r, math.min(g, b));
      final isNearWhite = r > 228 && g > 228 && b > 228 && (maxC - minC) < 22;
      if (isNearWhite) {
        pixels[i + 3] = 0;
      }
    }

    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      src.width,
      src.height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }

  Future<void> _pickGarment() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      imageQuality: 90,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    final processed = await _removeWhiteBackground(bytes);
    if (!mounted) return;
    setState(() {
      _garmentBytes = bytes;
      _garmentName = picked.name;
      _processedGarment = processed;
    });
  }

  /// Update landmark dengan smoothing antar frame agar gerakan halus.
  void updateLandmarks(LiveArTorsoLandmarks next) {
    setState(() {
      _smoothedLandmarks =
          LiveArTorsoLandmarks.lerp(_smoothedLandmarks, next, 0.32);
    });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _processedGarment?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        backgroundColor: _bgCream,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _inkDark),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Virtual Try-On • Live AR',
          style: TextStyle(
            color: _inkDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.center_focus_strong, color: _accentOrange),
            onPressed: () => updateLandmarks(LiveArTorsoLandmarks.fallback),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_cameraReady && _cameraController != null)
                        Transform.flip(
                          flipX: true,
                          child: CameraPreview(_cameraController!),
                        )
                      else
                        const ColoredBox(
                          color: Color(0xFF211D1A),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: Colors.white54,
                            ),
                          ),
                        ),
                      if (_processedGarment != null)
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _GarmentPainter(
                              image: _processedGarment!,
                              landmarks: _smoothedLandmarks,
                            ),
                          ),
                        ),
                      Positioned(
                        left: 14,
                        top: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 8,
                                color: Color(0xFFFF5B55),
                              ),
                              SizedBox(width: 6),
                              Text(
                                'LIVE CAMERA',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Pastikan bahu dan pinggang terlihat jelas di kamera.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFEFE3DA)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 48,
                        height: 48,
                        color: const Color(0xFFF6EFEA),
                        child: _garmentBytes != null
                            ? Image.memory(_garmentBytes!, fit: BoxFit.cover)
                            : const Icon(
                                Icons.checkroom_outlined,
                                color: Colors.black38,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _garmentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _inkDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'PNG transparan atau latar polos memberi hasil terbaik',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    TextButton.icon(
                      onPressed: _pickGarment,
                      style: TextButton.styleFrom(
                        foregroundColor: _accentOrange,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(Icons.upload_outlined, size: 18),
                      label: const Text(
                        'Ganti Baju',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GarmentPainter extends CustomPainter {
  const _GarmentPainter({
    required this.image,
    required this.landmarks,
  });

  final ui.Image image;
  final LiveArTorsoLandmarks landmarks;

  @override
  void paint(Canvas canvas, Size size) {
    final leftShoulder = Offset(
      landmarks.leftShoulder.dx * size.width,
      landmarks.leftShoulder.dy * size.height,
    );
    final rightShoulder = Offset(
      landmarks.rightShoulder.dx * size.width,
      landmarks.rightShoulder.dy * size.height,
    );
    final leftHip = Offset(
      landmarks.leftHip.dx * size.width,
      landmarks.leftHip.dy * size.height,
    );
    final rightHip = Offset(
      landmarks.rightHip.dx * size.width,
      landmarks.rightHip.dy * size.height,
    );

    final shoulderWidth = (rightShoulder.dx - leftShoulder.dx).abs();
    final hipWidth = (rightHip.dx - leftHip.dx).abs();
    final shoulderY = (leftShoulder.dy + rightShoulder.dy) / 2;
    final hipY = (leftHip.dy + rightHip.dy) / 2;
    final torsoHeight = hipY - shoulderY;

    final garmentWidth = math.max(shoulderWidth * 1.65, hipWidth * 1.35);
    final centerX = ((leftShoulder.dx + rightShoulder.dx) / 2 +
            (leftHip.dx + rightHip.dx) / 2) /
        2;
    final top = shoulderY - shoulderWidth * 0.14;
    final bottom = hipY + torsoHeight * 0.18;

    final dst = Rect.fromCenter(
      center: Offset(centerX, (top + bottom) / 2),
      width: garmentWidth,
      height: bottom - top,
    );
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );

    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.high
        ..blendMode = ui.BlendMode.multiply,
    );
  }

  @override
  bool shouldRepaint(covariant _GarmentPainter oldDelegate) {
    return oldDelegate.image != image || oldDelegate.landmarks != landmarks;
  }
}
