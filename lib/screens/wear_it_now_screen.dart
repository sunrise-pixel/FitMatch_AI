import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/try_on_fit_analysis.dart';
import '../services/wear_it_now_service.dart';
import '../widgets/tilted_upload_card.dart';

class WearItNowScreen extends StatefulWidget {
  const WearItNowScreen({super.key, this.authToken});
  final String? authToken;

  @override
  State<WearItNowScreen> createState() => _WearItNowScreenState();
}

class _WearItNowScreenState extends State<WearItNowScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _userPhoto;
  Uint8List? _outfitPhoto;
  TryOnFitAnalysis? _analysis;
  bool _loading = false;

  Future<void> _pickImage(bool isUser) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 90,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      if (isUser) {
        _userPhoto = bytes;
      } else {
        _outfitPhoto = bytes;
      }
    });
  }

  Future<void> _process() async {
    if (_userPhoto == null || _outfitPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih Foto Badan dan Foto Baju terlebih dahulu.'),
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await WearItNowService.instance.processTryOnAndFitCheck(
        userPhoto: _userPhoto!,
        outfitPhoto: _outfitPhoto!,
        authToken: widget.authToken,
      );
      if (!mounted) return;
      setState(() => _analysis = res);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1F0A24), Color(0xFF3A123E), Color(0xFF140618)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
            child: Column(
              children: [
                const Text(
                  'Saw It Online?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Text(
                  'Wear It Now.',
                  style: TextStyle(
                    color: Color(0xFFF472B6),
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Upload any outfit photo and try it on yourself.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TiltedUploadCard(
                        label: 'Your Photo',
                        icon: Icons.person_outline,
                        angle: -0.04,
                        imageBytes: _userPhoto,
                        onTap: () => _pickImage(true),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.add, color: Colors.white),
                      ),
                    ),
                    Expanded(
                      child: TiltedUploadCard(
                        label: 'Any Outfit',
                        icon: Icons.checkroom_outlined,
                        angle: 0.04,
                        imageBytes: _outfitPhoto,
                        onTap: () => _pickImage(false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loading ? null : _process,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF472B6),
                    foregroundColor: const Color(0xFF1F0A24),
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(
                    _loading ? 'Memproses AI...' : 'Coba & Analisis Kecocokan AI',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (_analysis != null) ...[
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF472B6),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '${_analysis!.matchScore}% Match • ${_analysis!.fitStatus}',
                                style: const TextStyle(
                                  color: Color(0xFF1F0A24),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _analysis!.sizeRecommendation,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '• Proporsi: ${_analysis!.proportionNote}\n'
                          '• Warna: ${_analysis!.colorHarmonyNote}\n'
                          '• Gaya: ${_analysis!.styleNote}\n'
                          '• Saran: ${_analysis!.improvementTip}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      children: [
                        if (_analysis!.resultImageBytes != null)
                          Image.memory(
                            _analysis!.resultImageBytes!,
                            width: double.infinity,
                            height: 360,
                            fit: BoxFit.cover,
                          ),
                        Positioned(
                          right: 14,
                          top: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF472B6),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'YOUR LOOK',
                              style: TextStyle(
                                color: Color(0xFF1F0A24),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 12,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF4ADE80),
                                    size: 16,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Custom look ready',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
