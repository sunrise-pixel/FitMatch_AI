import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/services/app_data.dart';
import '../services/ai_fit_service.dart';

const _ink = Color(0xFF292522);
const _orange = Color(0xFFC05621);
const _cream = Color(0xFFFFF9F5);
const _peach = Color(0xFFFDE8DC);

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

class _VirtualTryOnScreenState extends State<VirtualTryOnScreen> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _fullBodyBytes;
  Uint8List? _topBytes;
  String? _topName;
  Uint8List? _bottomBytes;
  String? _bottomName;

  bool _loading = false;
  FitAnalysisResult? _result;

  Future<void> _pickImage({
    required ImageSource source,
    required void Function(Uint8List bytes, String name) onPicked,
  }) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        onPicked(bytes, file.name);
        _result = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih gambar: $e')),
      );
    }
  }

  Future<void> _captureFromCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kamera tidak ditemukan.')),
        );
        return;
      }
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

      final bytes = await showDialog<Uint8List>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => Dialog(
          backgroundColor: _cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ambil Foto Full Body',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: Transform.flip(
                      flipX: true,
                      child: CameraPreview(controller),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          final shot = await controller.takePicture();
                          final data = await shot.readAsBytes();
                          if (ctx.mounted) Navigator.pop(ctx, data);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _orange,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.camera_alt, size: 16),
                        label: const Text('Ambil Foto'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      await controller.dispose();
      if (bytes != null && mounted) {
        setState(() {
          _fullBodyBytes = bytes;
          _result = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka kamera: $e')),
      );
    }
  }

  Future<void> _pickFromWardrobe() async {
    final items = <Map<String, String>>[
      {'name': 'Kemeja Linen Sand', 'category': 'Baju • Relaxed Fit'},
      {'name': 'Kaos Polo Hitam', 'category': 'Baju • Regular Fit'},
      {'name': 'Celana Chino Olive', 'category': 'Celana • Slim Fit'},
    ];
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lemari masih kosong.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final item = items[i];
          return ListTile(
            leading: const Icon(Icons.checkroom, color: _orange),
            title: Text(
              item['name'] ?? '',
              style: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
            ),
            subtitle: Text(item['category'] ?? ''),
            onTap: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Item "${item['name']}" dipilih. Upload foto baju/celana untuk analisis visual.',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _runAnalysis() async {
    if (_fullBodyBytes == null ||
        (_topBytes == null && _bottomBytes == null)) {
      return;
    }
    setState(() {
      _loading = true;
      _result = null;
    });
    try {
      final res = await AiFitService.instance.analyzeFit(
        fullBodyImage: _fullBodyBytes!,
        topImage: _topBytes,
        bottomImage: _bottomBytes,
        topName: _topName,
        bottomName: _bottomName,
      );
      if (!mounted) return;
      setState(() => _result = res);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menganalisis kecocokan: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.expand();
    final canAnalyze =
        _fullBodyBytes != null && (_topBytes != null || _bottomBytes != null);

    return ColoredBox(
      color: _cream,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Fit Checker & Rating',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Upload foto full body dan pakaian untuk cek kecocokan & skor AI.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
                const SizedBox(height: 16),

                // Slot 1: Foto Full Body (Wajib)
                _UploadCard(
                  title: '1. Foto Full Body Kamu (Wajib)',
                  subtitle: _fullBodyBytes != null
                      ? 'Foto full body siap dianalisis'
                      : 'Pilih dari Galeri atau ambil lewat Kamera',
                  bytes: _fullBodyBytes,
                  placeholderIcon: Icons.accessibility_new_rounded,
                  actions: [
                    OutlinedButton.icon(
                      onPressed: () => _pickImage(
                        source: ImageSource.gallery,
                        onPicked: (b, _) => _fullBodyBytes = b,
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: const Text('Galeri', style: TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _captureFromCamera,
                      icon: const Icon(Icons.camera_alt_outlined, size: 16),
                      label: const Text('Kamera', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Slot 2: Foto Baju atau Celana
                _UploadCard(
                  title: '2. Foto Baju atau Celana',
                  subtitle: [
                    if (_topName != null) 'Baju: $_topName',
                    if (_bottomName != null) 'Celana: $_bottomName',
                    if (_topName == null && _bottomName == null)
                      'Pilih gambar Baju, Celana, atau dari Lemari',
                  ].join(' • '),
                  bytes: _topBytes ?? _bottomBytes,
                  placeholderIcon: Icons.checkroom_outlined,
                  actions: [
                    OutlinedButton.icon(
                      onPressed: () => _pickImage(
                        source: ImageSource.gallery,
                        onPicked: (b, n) {
                          _topBytes = b;
                          _topName = n;
                        },
                      ),
                      icon: const Icon(Icons.add_photo_alternate_outlined,
                          size: 16),
                      label: Text(
                        _topBytes != null ? 'Baju ✓' : 'Baju',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton.icon(
                      onPressed: () => _pickImage(
                        source: ImageSource.gallery,
                        onPicked: (b, n) {
                          _bottomBytes = b;
                          _bottomName = n;
                        },
                      ),
                      icon: const Icon(Icons.straighten_outlined, size: 16),
                      label: Text(
                        _bottomBytes != null ? 'Celana ✓' : 'Celana',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: _pickFromWardrobe,
                      style: FilledButton.styleFrom(
                        backgroundColor: _ink,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: const Icon(Icons.checkroom, size: 15),
                      label: const Text('Lemari', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Tombol Aksi Utama
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: (!canAnalyze || _loading) ? null : _runAnalysis,
                    style: FilledButton.styleFrom(
                      backgroundColor: _orange,
                      disabledBackgroundColor: const Color(0xFFE5CEC1),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(
                      _loading
                          ? 'AI Sedang Menganalisis...'
                          : 'Try-On 100% & Nilai AI',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),

                if (_result != null) ...[
                  const SizedBox(height: 20),
                  _AnalysisResultPanel(result: _result!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UploadCard extends StatelessWidget {
  const _UploadCard({
    required this.title,
    required this.subtitle,
    required this.bytes,
    required this.placeholderIcon,
    required this.actions,
  });

  final String title;
  final String subtitle;
  final Uint8List? bytes;
  final IconData placeholderIcon;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEFE3DA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 72,
              height: 88,
              color: _peach.withValues(alpha: 0.5),
              child: bytes != null
                  ? Image.memory(bytes!, fit: BoxFit.cover)
                  : Icon(placeholderIcon, color: _orange, size: 30),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54, fontSize: 11),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 4, runSpacing: 6, children: actions),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalysisResultPanel extends StatelessWidget {
  const _AnalysisResultPanel({required this.result});
  final FitAnalysisResult result;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEBD9CE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (result.tryOnResultBytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                result.tryOnResultBytes!,
                width: double.infinity,
                height: 280,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SKOR KECOCOKAN',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${result.rating}%',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        '/ 100',
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      5,
                      (i) => Icon(
                        i < (result.rating / 20).round()
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: _orange,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F4EA),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      result.statusBadge,
                      style: const TextStyle(
                        color: Color(0xFF137333),
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ReviewItem(
            icon: Icons.palette_outlined,
            title: 'Kecocokan Warna',
            body: result.colorReview,
          ),
          const SizedBox(height: 10),
          _ReviewItem(
            icon: Icons.straighten_outlined,
            title: 'Kecocokan Potongan & Proporsi',
            body: result.proportionReview,
          ),
          const SizedBox(height: 10),
          _ReviewItem(
            icon: Icons.tips_and_updates_outlined,
            title: 'Rekomendasi Gaya & Saran',
            body: result.styleRecommendation,
          ),
        ],
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  const _ReviewItem({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _orange),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
