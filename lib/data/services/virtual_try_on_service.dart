import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class TryOnScoreResult {
  const TryOnScoreResult({
    required this.score,
    required this.verdict,
    required this.summary,
    required this.tips,
  });

  final int score;
  final String verdict;
  final String summary;
  final String tips;

  factory TryOnScoreResult.fromJson(Map<String, dynamic> json) {
    return TryOnScoreResult(
      score: (json['score'] as num?)?.round() ?? 85,
      verdict: json['verdict']?.toString() ?? 'Cocok',
      summary: json['summary']?.toString() ?? '',
      tips: json['tips']?.toString() ?? '',
    );
  }
}

class VirtualTryOnService {
  VirtualTryOnService._();

  static final VirtualTryOnService instance = VirtualTryOnService._();

  Future<String> generate({
    required Uint8List modelImage,
    required Uint8List garmentImage,
    required String garmentMimeType,
    Uint8List? pantsImage,
    String? pantsMimeType,
  }) async {
    final token = AuthService.instance.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir. Silakan login kembali.');
    }

    final payload = <String, dynamic>{
      'modelImage': _toDataUri(modelImage, 'image/jpeg'),
      'garmentImage': _toDataUri(garmentImage, garmentMimeType),
    };
    if (pantsImage != null && pantsImage.isNotEmpty) {
      payload['pantsImage'] =
          _toDataUri(pantsImage, pantsMimeType ?? 'image/jpeg');
    }

    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/ai/virtual-try-on'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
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

  Future<TryOnScoreResult> scoreOutfit({
    Uint8List? modelImage,
    Uint8List? garmentImage,
    String? garmentMimeType,
    Uint8List? pantsImage,
    String? pantsMimeType,
    String? garmentName,
    String? pantsName,
  }) async {
    final token = AuthService.instance.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir. Silakan login kembali.');
    }

    final payload = <String, dynamic>{
      if (garmentName != null) 'garmentName': garmentName,
      if (pantsName != null) 'pantsName': pantsName,
      if (modelImage != null && modelImage.isNotEmpty)
        'modelImage': _toDataUri(modelImage, 'image/jpeg'),
      if (garmentImage != null && garmentImage.isNotEmpty)
        'garmentImage': _toDataUri(garmentImage, garmentMimeType ?? 'image/jpeg'),
      if (pantsImage != null && pantsImage.isNotEmpty)
        'pantsImage': _toDataUri(pantsImage, pantsMimeType ?? 'image/jpeg'),
    };

    final response = await http
        .post(
          Uri.parse('$apiBaseUrl/ai/try-on-score'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 30));

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Respons skor AI bukan objek JSON.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ?? 'Gagal menghitung skor kecocokan AI.',
      );
    }
    return TryOnScoreResult.fromJson(decoded);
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
