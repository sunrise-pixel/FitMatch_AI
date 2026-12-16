import 'dart:convert';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AiService {
  static Future<String> sendMessage(
    String userMessage,
    List<String> wardrobeItems,
    List<String> catalogItems, {
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    final apiKey = dotenv.env['AI_API_KEY'] ?? '';
    final apiUrl = dotenv.env['AI_API_URL'] ?? '';
    if (apiUrl.isEmpty ||
        apiUrl.contains('MASUKKAN_API_URL') ||
        apiKey.isEmpty ||
        apiKey.contains('MASUKKAN_API_KEY')) {
      return imageBytes == null
          ? _fallbackReply(userMessage)
          : 'Foto berhasil dipilih. Untuk mengenali jenis pakaian, warna, motif, dan saran padu padan dari foto, isi AI_API_KEY dan AI_API_URL Gemini di file .env.';
    }

    final systemPrompt =
        "Kamu adalah FitBot, AI Fashion Stylist FitMatch. Bantu pengguna memadupadankan pakaian berdasarkan koleksi lemari (${wardrobeItems.join(', ')}) dan katalog (${catalogItems.join(', ')}). Jika ada foto, identifikasi jenis pakaian, warna, motif, potongan/siluet yang terlihat, lalu beri saran styling. Jangan menebak ukuran tubuh atau ukuran pakaian dari foto. Jawab dalam Bahasa Indonesia.";
    final parts = <Map<String, dynamic>>[
      {'text': '$systemPrompt\n\nPengguna: $userMessage'}
    ];
    if (imageBytes != null) {
      parts.add({
        'inlineData': {
          'mimeType': imageMimeType ?? 'image/jpeg',
          'data': base64Encode(imageBytes),
        }
      });
    }

    try {
      final response = await http
          .post(
            // ignore: undefined_identifier
            Uri.parse('$apiUrl?key=$apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {'parts': parts}
              ],
              'generationConfig': {'temperature': 0.7},
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final candidates = data['candidates'];
        if (candidates is List) {
          for (final candidate in candidates) {
            final parts = candidate?['content']?['parts'];
            if (parts is List) {
              final texts = parts
                  .whereType<Map>()
                  .map((part) => part['text'])
                  .whereType<String>()
                  .map((text) => text.trim())
                  .where((text) => text.isNotEmpty);
              if (texts.isNotEmpty) {
                return texts.join('\n\n');
              }
            }
          }
        }
        return 'AI tidak menghasilkan teks hasil. Coba kirim ulang pertanyaan atau foto.';
      }
      Map<String, dynamic>? errorBody;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) errorBody = decoded;
      } catch (_) {}
      final errorMessage = errorBody?['error']?['message'];
      if (errorMessage is String && errorMessage.isNotEmpty) {
        return 'AI API gagal (${response.statusCode}): $errorMessage';
      }
      return 'AI API merespons status ${response.statusCode}. Periksa konfigurasi Gemini di .env.';
    } on TimeoutException {
      return 'Permintaan AI melewati batas waktu 20 detik. Periksa koneksi internet lalu coba lagi.';
    } catch (e) {
      return 'Gagal terhubung ke AI. Periksa koneksi internet dan konfigurasi API.';
    }
  }

  static String _fallbackReply(String input) {
    final s = input.toLowerCase();
    if (s.contains('kuliah')) {
      return 'Untuk kuliah, coba kemeja linen sage, celana straight cut warna cream, dan sneakers putih. Look ini rapi tetapi tetap santai. 🌿';
    }
    if (s.contains('nongkrong') || s.contains('jalan')) {
      return 'Untuk nongkrong, kamu bisa pakai kaus putih oversized, outer denim, celana loose fit, dan sneakers.';
    }
    if (s.contains('formal') || s.contains('kerja')) {
      return 'Pilih kemeja polos atau blouse, celana bahan warna netral, dan loafers.';
    }
    return 'Halo! Aku FitBot. Tanyakan rekomendasi outfit, atau kirim foto pakaian untuk dianalisis setelah API Gemini dikonfigurasi.';
  }
}
