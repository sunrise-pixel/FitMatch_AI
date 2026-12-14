import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AiService {
  static Future<String> sendMessage(
    String userMessage,
    List<String> wardrobeItems,
    List<String> catalogItems, {
    String? imagePath,
  }) async {
    final apiKey = dotenv.env['AI_API_KEY'] ?? '';
    final apiUrl = dotenv.env['AI_API_URL'] ?? '';
    if (apiKey.isEmpty || apiKey.contains('MASUKKAN_API_KEY')) {
      return imagePath == null
          ? _fallbackReply(userMessage)
          : 'Foto berhasil dipilih. Untuk mengenali jenis pakaian, warna, motif, dan saran padu padan dari foto, isi AI_API_KEY dan AI_API_URL Gemini di file .env.';
    }

    final systemPrompt =
        "Kamu adalah FitBot, AI Fashion Stylist FitMatch. Bantu pengguna memadupadankan pakaian berdasarkan koleksi lemari (${wardrobeItems.join(', ')}) dan katalog (${catalogItems.join(', ')}). Jika ada foto, identifikasi jenis pakaian, warna, motif, potongan/siluet yang terlihat, lalu beri saran styling. Jangan menebak ukuran tubuh atau ukuran pakaian dari foto. Jawab dalam Bahasa Indonesia.";
    final parts = <Map<String, dynamic>>[
      {'text': '$systemPrompt\n\nPengguna: $userMessage'}
    ];
    if (imagePath != null) {
      final file = File(imagePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final ext = imagePath.toLowerCase().split('.').last;
        final mime = ext == 'png' ? 'image/png' : (ext == 'webp' ? 'image/webp' : 'image/jpeg');
        parts.add({
          'inline_data': {'mime_type': mime, 'data': base64Encode(bytes)}
        });
      }
    }

    try {
      final response = await http.post(
        Uri.parse('$apiUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'contents': [{'parts': parts}]}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates']?[0]?['content']?['parts']?[0]?['text'] ??
            _fallbackReply(userMessage);
      }
      return 'AI API merespons status ${response.statusCode}. Periksa konfigurasi Gemini di .env.';
    } catch (e) {
      return 'Gagal terhubung ke AI: $e';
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
