
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class AiService {
  static const String _apiUrl = '$apiBaseUrl/ai/chat';

  static Future<String> sendMessage(
    String userMessage,
    List<String> wardrobeItems,
    List<String> catalogItems, {
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    try {
      final Map<String, dynamic> requestBody = {
        'message': userMessage,
        'wardrobeItems': wardrobeItems,
        'catalogItems': catalogItems,
      };

      if (imageBytes != null && imageBytes.isNotEmpty) {
        requestBody['imageBase64'] = base64Encode(imageBytes);
        requestBody['imageMimeType'] = imageMimeType ?? 'image/jpeg';
      }

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 35));

      final dynamic data = jsonDecode(response.body);

     if (response.statusCode >= 200 && response.statusCode < 300) {
        if (data is Map && data['answer'] is String) {
          final answer = (data['answer'] as String).trim();

          if (answer.isNotEmpty) {
            return answer;
          }
        }

        return 'FitBot belum memberikan jawaban. Silakan coba lagi.';
      }

      if (data is Map && data['message'] != null) {
        return 'Backend error: ${data['message']}';
      }

      return 'Gagal menghubungi FitBot. Status: ${response.statusCode}';
    } on TimeoutException {
      return 'Permintaan AI terlalu lama. Coba lagi beberapa saat.';
    } catch (e) {
      return 'Gagal terhubung ke FitMatch Backend. Pastikan server berjalan.';
    }
  }
}
