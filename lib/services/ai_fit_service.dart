import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../data/services/auth_service.dart';

class FitAnalysisResult {
  const FitAnalysisResult({
    required this.rating,
    required this.statusBadge,
    required this.colorReview,
    required this.proportionReview,
    required this.styleRecommendation,
    this.tryOnResultBytes,
  });

  final int rating;
  final String statusBadge;
  final String colorReview;
  final String proportionReview;
  final String styleRecommendation;
  final Uint8List? tryOnResultBytes;
}

class AiFitService {
  AiFitService._();
  static final AiFitService instance = AiFitService._();

  Future<FitAnalysisResult> analyzeFit({
    required Uint8List fullBodyImage,
    Uint8List? topImage,
    Uint8List? bottomImage,
    String? topName,
    String? bottomName,
  }) async {
    final token = AuthService.instance.token;

    // Hubungkan ke Backend NestJS / Gemini Vision API / VTON API di sini:
    if (token != null && token.isNotEmpty) {
      try {
        Uint8List? vtonBytes;
        if (topImage != null) {
          final vtonRes = await http
              .post(
                Uri.parse('$apiBaseUrl/ai/virtual-try-on'),
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode({
                  'modelImage':
                      'data:image/jpeg;base64,${base64Encode(fullBodyImage)}',
                  'garmentImage':
                      'data:image/jpeg;base64,${base64Encode(topImage)}',
                  if (bottomImage != null)
                    'pantsImage':
                        'data:image/jpeg;base64,${base64Encode(bottomImage)}',
                }),
              )
              .timeout(const Duration(seconds: 60));

          if (vtonRes.statusCode >= 200 && vtonRes.statusCode < 300) {
            final data = jsonDecode(vtonRes.body) as Map<String, dynamic>;
            final uri = data['resultImage']?.toString() ?? '';
            if (uri.contains(',')) {
              vtonBytes = base64Decode(uri.split(',').last);
            }
          }
        }

        final scoreRes = await http
            .post(
              Uri.parse('$apiBaseUrl/ai/try-on-score'),
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'modelImage':
                    'data:image/jpeg;base64,${base64Encode(fullBodyImage)}',
                if (topImage != null)
                  'garmentImage':
                      'data:image/jpeg;base64,${base64Encode(topImage)}',
                if (bottomImage != null)
                  'pantsImage':
                      'data:image/jpeg;base64,${base64Encode(bottomImage)}',
                if (topName != null) 'garmentName': topName,
                if (bottomName != null) 'pantsName': bottomName,
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (scoreRes.statusCode >= 200 && scoreRes.statusCode < 300) {
          final json = jsonDecode(scoreRes.body) as Map<String, dynamic>;
          final rating = (json['score'] as num?)?.round() ?? 88;
          return FitAnalysisResult(
            rating: rating,
            statusBadge: rating >= 80
                ? 'SANGAT COCOK'
                : rating >= 60
                    ? 'CUKUP COCOK'
                    : 'KURANG COCOK',
            colorReview: json['summary']?.toString() ??
                'Tone warna pakaian selaras dengan warna kulit pada foto.',
            proportionReview:
                'Potongan bahu dan panjang torso terlihat seimbang dengan postur tubuh.',
            styleRecommendation: json['tips']?.toString() ??
                'Padukan dengan sepatu netral untuk tampilan lebih rapi.',
            tryOnResultBytes: vtonBytes,
          );
        }
      } catch (_) {
        // Fallback ke mode simulasi jika backend/API belum dikonfigurasi
      }
    }

    // Mode Simulasi (Dummy) agar aplikasi langsung bisa dites tanpa error
    await Future.delayed(const Duration(milliseconds: 900));
    final hasBoth = topImage != null && bottomImage != null;
    final rating = hasBoth ? 92 : 86;
    return FitAnalysisResult(
      rating: rating,
      statusBadge: 'SANGAT COCOK',
      colorReview:
          'Warna outfit memberikan kontras yang bersih dan menyatu baik dengan tone kulit Anda.',
      proportionReview: hasBoth
          ? 'Kombinasi atasan dan bawahan proporsional terhadap tinggi serta garis bahu pada foto full body.'
          : 'Potongan pakaian pas di area bahu dan torso; pilih bawahan bernuansa netral agar siluet makin seimbang.',
      styleRecommendation: hasBoth
          ? 'Rekomendasi ukuran M (Regular Fit). Padukan dengan sneakers putih atau loafers minimalis.'
          : 'Rekomendasi ukuran M. Tambahkan celana chino gelap atau denim lurus untuk tampilan kasual rapi.',
    );
  }
}
