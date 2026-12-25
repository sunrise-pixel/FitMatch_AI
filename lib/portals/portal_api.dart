import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../data/services/session_storage.dart';

const String portalApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:3000/api',
);

class PortalApi {
  PortalApi({required this.role});

  final String role;

  String get _tokenKey =>
      role == 'partner' ? 'fitmatch_partner_token' : 'fitmatch_developer_token';

  String? get token => readStorage(_tokenKey);

  Future<void> login(String email, String password) async {
    final response = await _request(
      'POST',
      '/auth/login',
      authenticated: false,
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
        'role': role
      },
    );
    final value = response['token']?.toString();
    if (value == null || value.isEmpty) {
      throw const FormatException('Backend tidak mengembalikan token login.');
    }
    writeStorage(_tokenKey, value);
  }

  Future<void> registerPartner({
    required String name,
    required String email,
    required String password,
    required String storeName,
  }) async {
    await _request(
      'POST',
      '/auth/partner/register',
      authenticated: false,
      body: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'storeName': storeName.trim(),
      },
    );
  }

  Future<void> logout() async {
    try {
      await _request('POST', '/auth/logout');
    } finally {
      removeStorage(_tokenKey);
    }
  }

  Future<Map<String, dynamic>> get(String path) => _request('GET', path);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) =>
      _request('POST', path, body: body);

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) =>
      _request('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _request('DELETE', path);

  Future<String> uploadImage(Uint8List bytes, String mimeType) async {
    if (!const {'image/jpeg', 'image/png', 'image/webp'}.contains(mimeType)) {
      throw const FormatException('Foto harus berformat JPEG, PNG, atau WebP.');
    }
    final dataUrl = 'data:$mimeType;base64,${base64Encode(bytes)}';
    final result = await post('/partner/media', body: {'dataUrl': dataUrl});
    final url = result['url']?.toString();
    if (url == null || url.isEmpty) {
      throw const FormatException('Backend tidak mengembalikan alamat foto.');
    }
    return resolveImageUrl(url);
  }

  String resolveImageUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null) return value;
    if (uri.hasScheme) return value;
    return Uri.parse(portalApiBaseUrl).resolve(value).toString();
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    final currentToken = token;
    if (authenticated && currentToken != null && currentToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $currentToken';
    } else if (authenticated) {
      throw Exception('Sesi portal berakhir. Silakan login kembali.');
    }

    final uri = Uri.parse('$portalApiBaseUrl$path');
    final requestBody = body == null ? null : jsonEncode(body);
    final request = switch (method) {
      'GET' => http.get(uri, headers: headers),
      'POST' => http.post(uri, headers: headers, body: requestBody),
      'PATCH' => http.patch(uri, headers: headers, body: requestBody),
      'DELETE' => http.delete(uri, headers: headers),
      _ => throw ArgumentError.value(
          method, 'method', 'Metode HTTP tidak didukung.'),
    };
    final response = await request.timeout(const Duration(seconds: 20));

    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw Exception('Backend mengirim respons yang tidak dapat dibaca.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Format respons server tidak valid.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['message'];
      throw Exception(
        message is List
            ? message.join(', ')
            : message?.toString() ?? 'Permintaan portal gagal.',
      );
    }
    return decoded;
  }
}
