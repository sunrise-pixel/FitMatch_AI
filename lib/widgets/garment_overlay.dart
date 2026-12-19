import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../models/garment_item.dart';
import '../ui/try_on/background_removal.dart';

class GarmentOverlay extends StatefulWidget {
  const GarmentOverlay({
    super.key,
    required this.garmentBytes,
    this.landmarks,
    this.rotationQuarterTurns = 0,
    this.onProcessingError,
  });

  final Uint8List? garmentBytes;
  final TorsoLandmarks? landmarks;
  final int rotationQuarterTurns;
  final ValueChanged<String>? onProcessingError;

  static ui.Rect calculateGarmentRect(
    ui.Size size, {
    TorsoLandmarks? landmarks,
    int rotationQuarterTurns = 0,
  }) {
    if (size.isEmpty) return ui.Rect.zero;
    if (landmarks != null && !landmarks.isReliable) return ui.Rect.zero;

    final points = landmarks ?? TorsoLandmarks.fallback;
    final turns = landmarks == null ? 0 : rotationQuarterTurns;
    final leftShoulder = _scalePoint(points.leftShoulder, size, turns);
    final rightShoulder = _scalePoint(points.rightShoulder, size, turns);
    final leftHip = _scalePoint(points.leftHip, size, turns);
    final rightHip = _scalePoint(points.rightHip, size, turns);

    final shoulderWidth = (rightShoulder.dx - leftShoulder.dx).abs();
    final shoulderY = (leftShoulder.dy + rightShoulder.dy) / 2;
    final hipY = (leftHip.dy + rightHip.dy) / 2;
    if (shoulderWidth < 1 || hipY <= shoulderY) return ui.Rect.zero;

    final torsoHeight = hipY - shoulderY;
    final hipWidth = (rightHip.dx - leftHip.dx).abs();
    final garmentWidth = math.max(shoulderWidth * 1.65, hipWidth * 1.35);
    final centerX =
        ((leftShoulder.dx + rightShoulder.dx) / 2 +
            (leftHip.dx + rightHip.dx) / 2) /
        2;
    final top = shoulderY - shoulderWidth * 0.14;
    final bottom = hipY + torsoHeight * 0.18;
    return ui.Rect.fromCenter(
      center: ui.Offset(centerX, (top + bottom) / 2),
      width: garmentWidth,
      height: bottom - top,
    );
  }

  static ui.Offset _scalePoint(
    ui.Offset point,
    ui.Size size,
    int quarterTurns,
  ) {
    final normalized = _rotatePoint(point, quarterTurns);
    return ui.Offset(
      normalized.dx.clamp(0.0, 1.0).toDouble() * size.width,
      normalized.dy.clamp(0.0, 1.0).toDouble() * size.height,
    );
  }

  static ui.Offset _rotatePoint(ui.Offset point, int quarterTurns) {
    switch (quarterTurns % 4) {
      case 1:
        return ui.Offset(1 - point.dy, point.dx);
      case 2:
        return ui.Offset(1 - point.dx, 1 - point.dy);
      case 3:
        return ui.Offset(point.dy, 1 - point.dx);
      default:
        return point;
    }
  }

  @override
  State<GarmentOverlay> createState() => _GarmentOverlayState();
}

class _GarmentOverlayState extends State<GarmentOverlay>
    with SingleTickerProviderStateMixin {
  ui.Image? _image;
  int _decodeRequest = 0;
  late final AnimationController _poseAnimation;
  late TorsoLandmarks? _fromLandmarks;
  late TorsoLandmarks? _targetLandmarks;

  @override
  void initState() {
    super.initState();
    _fromLandmarks = widget.landmarks;
    _targetLandmarks = widget.landmarks;
    _poseAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    )..value = 1;
    unawaited(_decodeGarment());
  }

  @override
  void didUpdateWidget(covariant GarmentOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.landmarks != widget.landmarks) {
      _fromLandmarks = _landmarksForPaint();
      _targetLandmarks = widget.landmarks;
      _poseAnimation.forward(from: 0);
    }
    if (!identical(oldWidget.garmentBytes, widget.garmentBytes)) {
      unawaited(_decodeGarment());
    }
  }

  TorsoLandmarks? _landmarksForPaint() {
    if (_fromLandmarks == null && _targetLandmarks == null) return null;
    if (_poseAnimation.value >= 1 && _targetLandmarks == null) return null;
    return TorsoLandmarks.lerp(
      _fromLandmarks ?? TorsoLandmarks.fallback,
      _targetLandmarks ?? TorsoLandmarks.fallback,
      Curves.easeOut.transform(_poseAnimation.value),
    );
  }

  Future<void> _decodeGarment() async {
    final request = ++_decodeRequest;
    final oldImage = _image;
    _image = null;
    oldImage?.dispose();

    final bytes = widget.garmentBytes;
    if (bytes == null) {
      if (mounted) setState(() {});
      return;
    }

    ui.Codec? codec;
    ui.FrameInfo? frame;
    try {
      codec = await ui.instantiateImageCodec(bytes, targetWidth: 700);
      frame = await codec.getNextFrame();
      final image = frame.image;
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) {
        throw StateError('Gambar tidak dapat dibaca.');
      }

      final pixels = Uint8List.fromList(
        byteData.buffer.asUint8List(
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        ),
      );
      removeSolidBackgroundFromRgba(pixels, image.width, image.height);

      final completer = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        pixels,
        image.width,
        image.height,
        ui.PixelFormat.rgba8888,
        completer.complete,
      );
      final processedImage = await completer.future;
      if (!mounted || request != _decodeRequest) {
        processedImage.dispose();
        return;
      }
      setState(() => _image = processedImage);
    } catch (error) {
      if (mounted && request == _decodeRequest) {
        widget.onProcessingError?.call(
          'Gambar baju tidak dapat diproses: $error',
        );
      }
    } finally {
      frame?.image.dispose();
      codec?.dispose();
    }
  }

  @override
  void dispose() {
    _decodeRequest++;
    _poseAnimation.dispose();
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.expand();
    return AnimatedBuilder(
      animation: _poseAnimation,
      builder: (context, _) => CustomPaint(
        painter: _GarmentPainter(
          image,
          _landmarksForPaint(),
          widget.rotationQuarterTurns,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _GarmentPainter extends CustomPainter {
  const _GarmentPainter(this.image, this.landmarks, this.rotationQuarterTurns);

  final ui.Image image;
  final TorsoLandmarks? landmarks;
  final int rotationQuarterTurns;

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    if (size.isEmpty) return;
    if (landmarks != null && !landmarks!.isReliable) return;
    final destination = GarmentOverlay.calculateGarmentRect(
      size,
      landmarks: landmarks,
      rotationQuarterTurns: rotationQuarterTurns,
    );
    if (destination.isEmpty) return;

    final points = landmarks ?? TorsoLandmarks.fallback;
    final shoulderAngle = math.atan2(
      points.rightShoulder.dy - points.leftShoulder.dy,
      points.rightShoulder.dx - points.leftShoulder.dx,
    );
    final shoulderCenterX =
        (points.leftShoulder.dx + points.rightShoulder.dx) / 2;
    final hipCenterX = (points.leftHip.dx + points.rightHip.dx) / 2;
    final yaw = (hipCenterX - shoulderCenterX).clamp(-0.35, 0.35).toDouble();

    final center = destination.center;
    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateZ(shoulderAngle)
      ..rotateY(yaw * 0.75)
      ..rotateX(-0.05);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.transform(transform.storage);
    canvas.translate(-center.dx, -center.dy);

    final srcRect = ui.Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );

    // 1. Soft drop shadow untuk kedalaman 3D
    canvas.drawImageRect(
      image,
      srcRect,
      destination.shift(const ui.Offset(0, 8)),
      ui.Paint()
        ..colorFilter = const ui.ColorFilter.mode(
          Color(0x55000000),
          ui.BlendMode.srcIn,
        )
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 12),
    );

    // 2. Gambar baju utama dengan blend multiply agar tepi putih menyatu
    canvas.drawImageRect(
      image,
      srcRect,
      destination,
      ui.Paint()
        ..filterQuality = ui.FilterQuality.high
        ..blendMode = ui.BlendMode.multiply,
    );

    // 3. Shading & highlight silinder dada agar kain terasa bervolume
    final shadingPaint = ui.Paint()
      ..shader = ui.Gradient.linear(
        destination.centerLeft,
        destination.centerRight,
        const [
          Color(0x28000000),
          Color(0x18FFFFFF),
          Color(0x28000000),
        ],
        const [0.0, 0.5, 1.0],
      )
      ..blendMode = ui.BlendMode.softLight;
    canvas.drawRect(destination, shadingPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GarmentPainter oldDelegate) {
    return !identical(oldDelegate.image, image) ||
        oldDelegate.landmarks != landmarks ||
        oldDelegate.rotationQuarterTurns != rotationQuarterTurns;
  }
}
