import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../ui/try_on/live_camera_controller.dart';
import '../ui/try_on/live_camera_preview.dart';

class ZetaFashionItem {
  const ZetaFashionItem({
    required this.id,
    required this.name,
    required this.category,
    required this.categoryLabel,
    required this.color,
    this.bytes,
    this.mimeType = 'image/png',
  });

  final String id;
  final String name;
  final String category; // top, jacket, pants, skirt, dress
  final String categoryLabel;
  final Color color;
  final Uint8List? bytes;
  final String mimeType;
}

class ZetaLiveFitScreen extends StatefulWidget {
  const ZetaLiveFitScreen({super.key});

  @override
  State<ZetaLiveFitScreen> createState() => _ZetaLiveFitScreenState();
}

class _ZetaLiveFitScreenState extends State<ZetaLiveFitScreen> {
  final ImagePicker _picker = ImagePicker();
  final LiveCameraController _cameraController = LiveCameraController();

  bool _cameraActive = false;
  bool _cameraReady = false;
  bool _bodyTracked = false;
  bool _garmentReady = false;
  String? _cameraError;
  int _cameraSessionKey = 0;

  String _selectedCategory = 'top';
  Uint8List? _activeGarmentBytes;
  String _activeGarmentMime = 'image/png';
  String _activeGarmentName = 'Belum ada pakaian dipilih';

  final List<ZetaFashionItem> _uploadedItems = [];

  static const List<Map<String, String>> _categories = [
    {'id': 'top', 'label': 'Baju / Atasan'},
    {'id': 'jacket', 'label': 'Jaket'},
    {'id': 'pants', 'label': 'Celana'},
    {'id': 'skirt', 'label': 'Rok'},
    {'id': 'dress', 'label': 'Dress'},
  ];

  void _startCamera() {
    setState(() {
      _cameraActive = true;
      _cameraReady = false;
      _bodyTracked = false;
      _cameraError = null;
      _cameraSessionKey++;
    });
  }

  Future<void> _uploadFashion() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 92,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final mime = file.mimeType ?? 'image/png';
      final item = ZetaFashionItem(
        id: 'upload-${DateTime.now().millisecondsSinceEpoch}',
        name: file.name,
        category: _selectedCategory,
        categoryLabel: _categoryLabel(_selectedCategory),
        color: const Color(0xFF1F2937),
        bytes: bytes,
        mimeType: mime,
      );
      setState(() {
        _uploadedItems.insert(0, item);
        _activeGarmentBytes = bytes;
        _activeGarmentMime = mime;
        _activeGarmentName = item.name;
        if (!_cameraActive) {
          _cameraActive = true;
          _cameraReady = false;
          _cameraError = null;
          _cameraSessionKey++;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunggah gambar pakaian: $e')),
      );
    }
  }

  void _selectItem(ZetaFashionItem item) {
    setState(() {
      _selectedCategory = item.category;
      _activeGarmentBytes = item.bytes;
      _activeGarmentMime = item.mimeType;
      _activeGarmentName = item.name;
    });
  }

  void _cycleProduct() {
    if (_uploadedItems.isEmpty) {
      _uploadFashion();
      return;
    }
    final currentIdx = _uploadedItems.indexWhere(
      (e) => e.bytes == _activeGarmentBytes,
    );
    final nextIdx = (currentIdx + 1) % _uploadedItems.length;
    _selectItem(_uploadedItems[nextIdx]);
  }

  Future<void> _captureScreenshot() async {
    if (!_cameraActive || !_cameraReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aktifkan kamera terlebih dahulu sebelum mengambil screenshot.'),
        ),
      );
      return;
    }
    final pngBytes = await _cameraController.capture();
    if (!mounted) return;
    if (pngBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menangkap gambar dari kamera.'),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF141416),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.camera_alt_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Hasil ZETA LiveFit',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: Image.memory(pngBytes, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Tutup'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          final ts = DateTime.now().millisecondsSinceEpoch;
                          _cameraController.downloadImage(
                            pngBytes,
                            filename: 'zeta_livefit_$ts.png',
                          );
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Hasil Virtual Try-On disimpan!'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Simpan Hasil'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _resetTryOn() {
    setState(() {
      _activeGarmentBytes = null;
      _activeGarmentName = 'Belum ada pakaian dipilih';
      _garmentReady = false;
    });
  }

  String _categoryLabel(String id) {
    return _categories.firstWhere(
      (c) => c['id'] == id,
      orElse: () => {'label': 'Atasan'},
    )['label']!;
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF13141A),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'ZETA LiveFit',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'AI Real-Time Virtual Try-On',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
      body: isWide
          ? Row(
              children: [
                Expanded(flex: 7, child: _buildCameraViewport()),
                Container(
                  width: 360,
                  color: const Color(0xFF13141A),
                  child: _buildControlPanel(),
                ),
              ],
            )
          : Column(
              children: [
                Expanded(flex: 6, child: _buildCameraViewport()),
                Expanded(
                  flex: 4,
                  child: Container(
                    color: const Color(0xFF13141A),
                    child: _buildControlPanel(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildCameraViewport() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: const Color(0xFF171821)),
            if (_cameraActive)
              LiveCameraPreview(
                key: ValueKey(_cameraSessionKey),
                controller: _cameraController,
                garmentBytes: _activeGarmentBytes,
                garmentMimeType: _activeGarmentMime,
                garmentCategory: _selectedCategory,
                onReady: () {
                  if (!mounted) return;
                  setState(() {
                    _cameraReady = true;
                    _cameraError = null;
                  });
                },
                onError: (msg) {
                  if (!mounted) return;
                  setState(() {
                    _cameraError = msg;
                    _cameraReady = false;
                  });
                },
                onBodyTracking: (tracked) {
                  if (!mounted || _bodyTracked == tracked) return;
                  setState(() => _bodyTracked = tracked);
                },
                onGarmentReady: (ready) {
                  if (!mounted || _garmentReady == ready) return;
                  setState(() => _garmentReady = ready);
                },
              )
            else
              _buildCameraPlaceholder(),
            if (_cameraError != null) _buildErrorOverlay(_cameraError!),
            Positioned(
              top: 14,
              left: 14,
              right: 14,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatusPill(
                    icon: _cameraReady
                        ? Icons.videocam_rounded
                        : Icons.videocam_off_rounded,
                    label: _cameraReady
                        ? 'LIVE • Kamera Aktif'
                        : (_cameraActive ? 'Menghubungkan...' : 'Kamera Nonaktif'),
                    color: _cameraReady
                        ? const Color(0xFF10B981)
                        : Colors.white54,
                  ),
                  if (_cameraReady)
                    _StatusPill(
                      icon: _bodyTracked
                          ? Icons.accessibility_new_rounded
                          : Icons.searching_rounded,
                      label: _bodyTracked
                          ? 'Tubuh Terdeteksi'
                          : 'Mencari Pose Tubuh...',
                      color: _bodyTracked
                          ? const Color(0xFF6366F1)
                          : const Color(0xFFF59E0B),
                    ),
                ],
              ),
            ),
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: _buildFloatingActionBar(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraPlaceholder() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_front_rounded,
                size: 48,
                color: Color(0xFF818CF8),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Aktifkan Kamera untuk ZETA LiveFit',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Unggah foto pakaian dan aktifkan kamera untuk mencoba pakaian secara real-time dengan deteksi pose AI.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 13),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _startCamera,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Aktifkan Kamera'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorOverlay(String message) {
    return Container(
      color: Colors.black87,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 44),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _startCamera,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          _ActionButton(
            icon: Icons.upload_rounded,
            label: 'Upload Fashion',
            onTap: _uploadFashion,
            primary: true,
          ),
          _ActionButton(
            icon: Icons.swap_horiz_rounded,
            label: 'Ganti Produk',
            onTap: _cycleProduct,
          ),
          _ActionButton(
            icon: Icons.camera_alt_rounded,
            label: 'Capture',
            onTap: _captureScreenshot,
          ),
          _ActionButton(
            icon: Icons.refresh_rounded,
            label: 'Reset',
            onTap: _resetTryOn,
          ),
        ],
      ),
    );
  }

  Widget _buildControlPanel() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Kategori Pakaian',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _categories.map((cat) {
            final selected = _selectedCategory == cat['id'];
            return ChoiceChip(
              label: Text(cat['label']!),
              selected: selected,
              onSelected: (_) => setState(() => _selectedCategory = cat['id']!),
              selectedColor: const Color(0xFF6366F1),
              backgroundColor: const Color(0xFF1E202B),
              labelStyle: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Produk Fashion',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton.icon(
              onPressed: _uploadFashion,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: const Text('Unggah'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Aktif: $_activeGarmentName',
          style: const TextStyle(color: Colors.white54, fontSize: 12),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        if (_uploadedItems.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1C26),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white10),
            ),
            child: const Text(
              'Belum ada produk diunggah. Klik "Upload Fashion" untuk mengunggah baju, jaket, celana, atau rok (disarankan PNG transparan atau latar polos).',
              style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _uploadedItems.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (context, index) {
              final item = _uploadedItems[index];
              final isSelected = item.bytes == _activeGarmentBytes;
              return InkWell(
                onTap: () => _selectItem(item),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1C26),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF6366F1)
                          : Colors.white10,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: item.bytes != null
                              ? Image.memory(item.bytes!, fit: BoxFit.contain)
                              : const Icon(Icons.checkroom, color: Colors.white38),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        item.categoryLabel,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? const Color(0xFF6366F1) : const Color(0xFF232533),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
