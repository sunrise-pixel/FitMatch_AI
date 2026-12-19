import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/services/app_data.dart';
import '../models/garment_item.dart';
import '../ui/try_on/live_camera_preview.dart';
import '../widgets/garment_overlay.dart';

const _ink = Color(0xFF292522);
const _orange = Color(0xFFC05621);
const _cream = Color(0xFFFFF9F5);

class VirtualTryOnScreen extends StatefulWidget {
  const VirtualTryOnScreen({
    super.key,
    this.active = true,
    this.onBuyViaChat,
  });

  final bool active;
  final ValueChanged<String>? onBuyViaChat;

  @override
  State<VirtualTryOnScreen> createState() => _VirtualTryOnScreenState();
}

class _VirtualTryOnScreenState extends State<VirtualTryOnScreen>
    with WidgetsBindingObserver {
  final ImagePicker _imagePicker = ImagePicker();
  CameraController? _cameraController;
  GarmentItem? _activeGarment;
  String? _cameraError;
  bool _cameraInitializing = false;
  bool _webCameraReady = false;
  bool _bodyTracked = false;
  bool _webGarmentReady = false;
  int _cameraOperation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.active && !kIsWeb) {
      unawaited(_initializeCamera());
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_restoreLostImage());
    }
  }

  @override
  void didUpdateWidget(covariant VirtualTryOnScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    if (!widget.active) {
      unawaited(_releaseCamera());
      _webCameraReady = false;
      _bodyTracked = false;
    } else if (!kIsWeb) {
      unawaited(_initializeCamera());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb || !widget.active) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_initializeCamera());
    } else {
      unawaited(_releaseCamera());
    }
  }

  Future<void> _initializeCamera() async {
    if (!mounted ||
        !widget.active ||
        kIsWeb ||
        _cameraInitializing ||
        (_cameraController?.value.isInitialized ?? false)) {
      return;
    }

    final operation = ++_cameraOperation;
    setState(() {
      _cameraInitializing = true;
      _cameraError = null;
    });

    CameraController? candidate;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'Kamera tidak ditemukan.');
      }
      final camera = cameras.firstWhere(
        (description) => description.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      candidate = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await candidate.initialize();
      if (!mounted || operation != _cameraOperation || !widget.active) return;

      _cameraController = candidate;
      candidate = null;
      setState(() => _cameraError = null);
    } catch (error) {
      if (mounted && operation == _cameraOperation) {
        setState(() => _cameraError = _cameraErrorMessage(error));
      }
    } finally {
      await candidate?.dispose();
      if (mounted && operation == _cameraOperation) {
        setState(() => _cameraInitializing = false);
      }
    }
  }

  Future<void> _releaseCamera() async {
    _cameraOperation++;
    final controller = _cameraController;
    _cameraController = null;
    if (mounted) {
      setState(() => _cameraInitializing = false);
    }
    await controller?.dispose();
  }

  String _cameraErrorMessage(Object error) {
    if (error is CameraException) {
      switch (error.code) {
        case 'CameraAccessDenied':
        case 'CameraAccessDeniedWithoutPrompt':
          return 'Izin kamera ditolak. Izinkan kamera di pengaturan perangkat.';
        case 'CameraAccessRestricted':
          return 'Akses kamera dibatasi oleh perangkat.';
        case 'NoCamera':
          return error.description ?? 'Kamera tidak ditemukan.';
        default:
          return error.description?.isNotEmpty == true
              ? error.description!
              : 'Kamera gagal diaktifkan (${error.code}).';
      }
    }
    return 'Kamera gagal diaktifkan: $error';
  }

  Future<void> _restoreLostImage() async {
    try {
      final response = await _imagePicker.retrieveLostData();
      if (response.isEmpty) return;
      final files = response.files;
      if (files != null && files.isNotEmpty) {
        await _setActiveGarment(files.first);
      } else if (response.exception != null) {
        _showMessage(
          'Pemulihan gambar gagal: ${response.exception!.code}',
        );
      }
    } catch (error) {
      _showMessage('Pemulihan gambar gagal: $error');
    }
  }

  Future<void> _pickGarment() async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
      );
      if (file != null) await _setActiveGarment(file);
    } catch (error) {
      _showMessage('Gagal memilih gambar baju: $error');
    }
  }

  Future<void> _setActiveGarment(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw StateError('File gambar kosong.');
    }
    if (bytes.length > 10 * 1024 * 1024) {
      throw StateError('Ukuran gambar maksimal 10 MB.');
    }
    if (!mounted) return;

    setState(() {
      _activeGarment = GarmentItem(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        name: file.name.isNotEmpty ? file.name : 'Baju pilihan',
        mimeType: _mimeType(file.mimeType, file.name),
        bytes: bytes,
      );
      _webGarmentReady = false;
    });
  }

  String _mimeType(String? providedType, String fileName) {
    final type = providedType?.split(';').first.toLowerCase();
    if (type == 'image/png' || type == 'image/webp' || type == 'image/jpeg') {
      return type!;
    }
    final extension = fileName.toLowerCase().split('.').last;
    if (extension == 'png') return 'image/png';
    if (extension == 'webp') return 'image/webp';
    return 'image/jpeg';
  }

  bool _saveActiveGarment() {
    final garment = _activeGarment;
    if (garment == null) return false;
    final alreadySaved = AppData.I.clothes.any(
      (item) =>
          item.name == garment.name &&
          identical(item.imageBytes, garment.bytes),
    );
    if (!alreadySaved) {
      AppData.I.add(
        Clothing(
          garment.name,
          'Atasan',
          'Virtual Try-On',
          imageBytes: garment.bytes,
        ),
      );
    }
    return !alreadySaved;
  }

  void _openWardrobe() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: AnimatedBuilder(
          animation: AppData.I,
          builder: (context, _) {
            final garments = AppData.I.clothes
                .where((item) => item.imageBytes != null)
                .toList();
            return SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.68,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7DDD7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lemari Virtual',
                                style: TextStyle(
                                  color: _ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Simpan dan pilih kembali pakaianmu.',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                          tooltip: 'Tutup lemari',
                        ),
                      ],
                    ),
                    if (_activeGarment != null) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            final saved = _saveActiveGarment();
                            _showMessage(
                              saved
                                  ? 'Baju disimpan ke Lemari.'
                                  : 'Baju ini sudah ada di Lemari.',
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _orange,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.bookmark_add_outlined),
                          label: Text(
                            'Simpan ${_activeGarment!.name} ke Lemari',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'PILIH DARI LEMARI',
                      style: TextStyle(
                        color: _orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: garments.isEmpty
                          ? const Center(
                              child: Text(
                                'Belum ada baju tersimpan.\nPilih foto, lalu simpan ke Lemari.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.black54,
                                  height: 1.5,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: garments.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final clothing = garments[index];
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  leading: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: SizedBox(
                                      width: 52,
                                      height: 58,
                                      child: Image.memory(
                                        clothing.imageBytes!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const _GarmentPlaceholder(),
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    clothing.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _ink,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(clothing.category),
                                  trailing: TextButton(
                                    onPressed: () {
                                      _selectFromWardrobe(clothing);
                                      Navigator.pop(sheetContext);
                                    },
                                    child: const Text(
                                      'Pakai',
                                      style: TextStyle(color: _orange),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _selectFromWardrobe(Clothing clothing) {
    final bytes = clothing.imageBytes;
    if (bytes == null) return;
    setState(() {
      _activeGarment = GarmentItem(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        name: clothing.name,
        mimeType: _mimeType(null, clothing.imagePath ?? clothing.name),
        bytes: bytes,
      );
      _webGarmentReady = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool get _cameraReady => kIsWeb
      ? _webCameraReady
      : (_cameraController?.value.isInitialized ?? false);

  DeviceOrientation _cameraOrientation(CameraController controller) {
    final value = controller.value;
    return value.isRecordingVideo
        ? value.recordingOrientation!
        : (value.previewPauseOrientation ??
            value.lockedCaptureOrientation ??
            value.deviceOrientation);
  }

  Size _cameraPreviewSize(CameraController controller) {
    final previewSize = controller.value.previewSize!;
    final orientation = _cameraOrientation(controller);
    final isLandscape = orientation == DeviceOrientation.landscapeLeft ||
        orientation == DeviceOrientation.landscapeRight;
    return isLandscape
        ? Size(previewSize.width, previewSize.height)
        : Size(previewSize.height, previewSize.width);
  }

  int _cameraPreviewQuarterTurns(CameraController controller) {
    if (defaultTargetPlatform != TargetPlatform.android) return 0;
    switch (_cameraOrientation(controller)) {
      case DeviceOrientation.landscapeRight:
        return 1;
      case DeviceOrientation.portraitDown:
        return 2;
      case DeviceOrientation.landscapeLeft:
        return 3;
      case DeviceOrientation.portraitUp:
        return 0;
    }
  }

  Widget _cameraFeed() {
    if (kIsWeb) {
      return LiveCameraPreview(
        garmentBytes: _activeGarment?.bytes,
        garmentMimeType: _activeGarment?.mimeType ?? 'image/png',
        onReady: () {
          if (!mounted) return;
          setState(() {
            _webCameraReady = true;
            _cameraError = null;
          });
        },
        onError: (message) {
          if (!mounted) return;
          setState(() {
            _webCameraReady = false;
            _bodyTracked = false;
            _cameraError = message;
          });
        },
        onBodyTracking: (tracked) {
          if (mounted) setState(() => _bodyTracked = tracked);
        },
        onGarmentReady: (ready) {
          if (mounted) setState(() => _webGarmentReady = ready);
        },
      );
    }

    final controller = _cameraController;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.previewSize == null) {
      return _cameraPlaceholder();
    }
    final previewSize = _cameraPreviewSize(controller);
    return FittedBox(
      fit: BoxFit.cover,
      alignment: Alignment.center,
      child: SizedBox(
        width: previewSize.width,
        height: previewSize.height,
        child: Transform.flip(
          flipX: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(controller),
              if (_activeGarment != null)
                IgnorePointer(
                  child: GarmentOverlay(
                    key: ValueKey(_activeGarment!.id),
                    garmentBytes: _activeGarment!.bytes,
                    rotationQuarterTurns:
                        _cameraPreviewQuarterTurns(controller),
                    onProcessingError: _showMessage,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cameraPlaceholder() {
    final error = _cameraError;
    final initializing = _cameraInitializing;
    return ColoredBox(
      color: const Color(0xFF211D1A),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (initializing && error == null)
                const CircularProgressIndicator(color: Colors.white)
              else
                const Icon(
                  Icons.no_photography_outlined,
                  color: Colors.white,
                  size: 36,
                ),
              const SizedBox(height: 12),
              Text(
                error ??
                    (initializing
                        ? 'Menyiapkan kamera depan...'
                        : 'Kamera belum aktif.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              if (error != null || !initializing) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => unawaited(_initializeCamera()),
                  child: const Text('Coba lagi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _liveBadge() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xCC171411),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 8, color: Color(0xFFFF5B55)),
            SizedBox(width: 7),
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
    );
  }

  Widget _cameraStage() {
    final guidance = kIsWeb && _cameraReady && !_bodyTracked
        ? 'Pastikan bahu dan pinggang terlihat jelas di kamera. Belum terdeteksi jelas.'
        : kIsWeb && _activeGarment != null && !_webGarmentReady
            ? 'Pastikan bahu dan pinggang terlihat jelas di kamera. Gunakan PNG transparan atau latar polos.'
            : !kIsWeb && _cameraReady
                ? 'Pastikan bahu dan pinggang terlihat jelas di kamera. Posisi baju masih estimasi.'
                : 'Pastikan bahu dan pinggang terlihat jelas di kamera.';
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _cameraFeed(),
          Positioned(left: 14, top: 14, child: _liveBadge()),
          if (_cameraReady)
            Positioned(
              right: 14,
              top: 14,
              child: _trackingBadge(
                kIsWeb
                    ? (_bodyTracked ? 'AI TRACKING' : 'POSISIKAN BADAN')
                    : 'POSISI ESTIMASI',
                isTracking: kIsWeb && _bodyTracked,
              ),
            ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xCC171411),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                guidance,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _trackingBadge(String label, {required bool isTracking}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xCC171411),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isTracking ? Icons.auto_awesome : Icons.center_focus_weak,
            size: 12,
            color: isTracking ? const Color(0xFFB7F0C0) : Colors.orangeAccent,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _garmentPanel() {
    final garment = _activeGarment;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0E4DD)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C292522),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 58,
              height: 66,
              child: garment == null
                  ? const _GarmentPlaceholder()
                  : Image.memory(
                      garment.bytes,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const _GarmentPlaceholder(),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  garment?.name ?? 'Pilih baju untuk dicoba',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'PNG transparan atau latar polos terbaik',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.black54, fontSize: 10),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickGarment,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _orange,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          side: const BorderSide(color: Color(0xFFE5CEC1)),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.add_photo_alternate_outlined,
                            size: 15),
                        label: const Text(
                          'Ganti Baju',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _openWardrobe,
                        style: FilledButton.styleFrom(
                          backgroundColor: _ink,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.checkroom_outlined, size: 15),
                        label: const Text(
                          'Lemari',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraOperation++;
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) unawaited(controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.expand();
    return ColoredBox(
      color: _cream,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Virtual Try-On • Live AR',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (widget.onBuyViaChat != null)
                        IconButton(
                          tooltip: 'Beli via Chat AI',
                          onPressed: _activeGarment == null
                              ? null
                              : () => widget.onBuyViaChat!(
                                    _activeGarment!.name,
                                  ),
                          icon: const Icon(
                            Icons.chat_bubble_outline,
                            color: _orange,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(child: _cameraStage()),
                const SizedBox(height: 12),
                _garmentPanel(),
                const SizedBox(height: 5),
                const Text(
                  'Overlay 2D perkiraan • gunakan PNG transparan atau foto berlatar polos.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontSize: 9),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GarmentPlaceholder extends StatelessWidget {
  const _GarmentPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFF4E8DE),
      child: Center(
        child: Icon(Icons.checkroom, color: _orange, size: 26),
      ),
    );
  }
}
