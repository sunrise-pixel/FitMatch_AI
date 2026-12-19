import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class VirtualTryOnService {
  VirtualTryOnService._();

  static final VirtualTryOnService instance = VirtualTryOnService._();

  Future<String> generate({
    required Uint8List modelImage,
    required Uint8List garmentImage,
    required String garmentMimeType,
  }) async {
    final token = AuthService.instance.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir. Silakan login kembali.');
    }

    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/ai/virtual-try-on'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'modelImage': _toDataUri(modelImage, 'image/jpeg'),
            'garmentImage': _toDataUri(garmentImage, garmentMimeType),
          }),
        )
        .timeout(const Duration(seconds: 90));

    final Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Respons bukan objek JSON.');
      }
      body = decoded;
    } on FormatException {
      throw Exception('Backend mengirim respons Try-On yang tidak valid.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body['message'];
      throw Exception(
        message is List
            ? message.join(', ')
            : message?.toString() ?? 'Virtual Try-On gagal diproses.',
      );
    }

    final result = body['resultImage']?.toString();
    if (result == null || result.isEmpty) {
      throw Exception('Backend tidak mengembalikan gambar hasil Try-On.');
    }
    return result;
  }

  String _toDataUri(Uint8List bytes, String mimeType) {
    const supportedTypes = {'image/jpeg', 'image/png', 'image/webp'};
    if (!supportedTypes.contains(mimeType)) {
      throw Exception('Format gambar harus JPEG, PNG, atau WebP.');
    }
    if (bytes.isEmpty) throw Exception('Gambar tidak boleh kosong.');
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }
}
