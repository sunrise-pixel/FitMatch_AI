import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_data.dart';
import 'session_storage.dart';

const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:3000/api',
);

bool _isValidEmail(String email) {
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
}

class UserAccount {
  final String name;
  final String email;
  final String password;
  final String role;

  const UserAccount({
    required this.name,
    required this.email,
    required this.password,
    this.role = 'user',
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  bool get isAdmin => role == 'admin';
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  UserAccount? _currentUser;
  String? _token;

  UserAccount? get currentUser => _currentUser;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  String? get token => _token;

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final decoded = jsonDecode(response.body);

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    throw Exception('Format respons server tidak valid.');
  }

  String _errorMessage(Map<String, dynamic> data) {
    final message = data['message'];

    if (message is List) return message.join(', ');
    if (message is String && message.isNotEmpty) return message;

    return 'Terjadi kesalahan pada server.';
  }

  UserAccount _userFromJson(Map<String, dynamic> json) {
    return UserAccount(
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      password: '',
      role: json['role']?.toString() ?? 'user',
    );
  }

  void _saveUser(Map<String, dynamic> data) {
    _token = data['token']?.toString();
    if (_token != null && _token!.isNotEmpty) {
      writeStorage('fitmatch_token', _token!);
    }

    final userData = data['user'];

    if (userData is Map<String, dynamic>) {
      _currentUser = _userFromJson(userData);

      if (!_currentUser!.isAdmin) {
        AppData.I.saveProfile(
          _currentUser!.name,
          AppData.I.style,
        );
      }
    }
  }

  Future<String?> login(
    String email,
    String password, {
    required String expectedRole,
  }) async {
    if (expectedRole != 'user' && expectedRole != 'admin') {
      return 'Pilihan role tidak valid.';
    }

    if (!_isValidEmail(email)) {
      return 'Format email tidak valid.';
    }

    if (password.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }

    try {
      final response = await http
          .post(
            Uri.parse('$apiBaseUrl/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'password': password,
              'role': expectedRole,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = _decodeResponse(response);

      if (response.statusCode != 200 && response.statusCode != 201) {
        return _errorMessage(data);
      }

      _saveUser(data);
      return null;
    } catch (e) {
      return 'Tidak dapat terhubung ke server. Pastikan backend aktif.';
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedName.length < 3) {
      return 'Nama minimal 3 karakter.';
    }

    if (!_isValidEmail(normalizedEmail)) {
      return 'Format email tidak valid.';
    }

    if (password.length < 6) {
      return 'Kata sandi minimal 6 karakter.';
    }

    try {
      final response = await http
          .post(
            Uri.parse('$apiBaseUrl/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': normalizedName,
              'email': normalizedEmail,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = _decodeResponse(response);

      if (response.statusCode != 200 && response.statusCode != 201) {
        return _errorMessage(data);
      }

      _saveUser(data);
      return null;
    } catch (e) {
      return 'Tidak dapat terhubung ke server. Pastikan backend aktif.';
    }
  }

  Future<String?> refreshProfile() async {
    if (_token == null) {
      return 'Silakan login kembali.';
    }

    try {
      final response = await http.get(
        Uri.parse('$apiBaseUrl/auth/me'),
        headers: {
          'Authorization': 'Bearer $_token',
        },
      );

      final data = _decodeResponse(response);

      if (response.statusCode != 200) {
        return _errorMessage(data);
      }

      _currentUser = _userFromJson(data);

      if (!_currentUser!.isAdmin) {
        AppData.I.saveProfile(
          _currentUser!.name,
          AppData.I.style,
        );
      }

      return null;
    } catch (e) {
      return 'Gagal mengambil profil pengguna.';
    }
  }

  Future<bool> restoreSession() async {
    final saved = readStorage('fitmatch_token');
    if (saved == null || saved.isEmpty) return false;
    _token = saved;
    try {
      await refreshProfile();
      return true;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      // Hanya logout jika token benar-benar ditolak (401 / tidak valid), bukan karena error jaringan sementara.
      if (msg.contains('401') ||
          msg.contains('unauthorized') ||
          msg.contains('berakhir') ||
          msg.contains('tidak valid')) {
        _token = null;
        removeStorage('fitmatch_token');
        return false;
      }
      return true;
    }
  }

  Future<void> logout() async {
    final oldToken = _token;

    try {
      if (oldToken != null) {
        await http.post(
          Uri.parse('$apiBaseUrl/auth/logout'),
          headers: {
            'Authorization': 'Bearer $oldToken',
          },
        );
      }
    } catch (_) {
      // Tetap logout secara lokal jika server tidak tersedia.
    } finally {
      _token = null;
      removeStorage('fitmatch_token');
      _currentUser = null;
    }
  }
}
