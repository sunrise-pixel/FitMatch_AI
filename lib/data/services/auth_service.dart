import 'app_data.dart';

bool _isValidEmail(String email) {
  final normalized = email.trim();
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalized);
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

  final List<UserAccount> _users = [
    const UserAccount(
      name: 'Maula Adiba',
      email: 'demo@fitmatch.ai',
      password: 'password123',
      role: 'user',
    ),
    const UserAccount(
      name: 'Administrator',
      email: 'admin@fitmatch.ai',
      password: 'admin123',
      role: 'admin',
    ),
  ];

  UserAccount? _currentUser;
  UserAccount? get currentUser => _currentUser;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  Future<String?> login(
    String email,
    String password, {
    required String expectedRole,
  }) async {
    if (expectedRole != 'user' && expectedRole != 'admin') {
      return 'Pilihan role tidak valid.';
    }
    if (!_isValidEmail(email)) return 'Format email tidak valid.';
    if (password.isEmpty) return 'Kata sandi wajib diisi.';

    await Future.delayed(const Duration(milliseconds: 450));
    final normalizedEmail = email.trim().toLowerCase();

    UserAccount? matched;
    for (final user in _users) {
      if (user.email.toLowerCase() == normalizedEmail &&
          user.password == password) {
        matched = user;
        break;
      }
    }

    if (matched == null) return 'Email atau kata sandi salah.';
    if (matched.role != expectedRole) {
      return expectedRole == 'admin'
          ? 'Akun ini bukan akun Admin. Pilih login User.'
          : 'Akun ini memiliki akses Admin. Pilih login Admin.';
    }

    _currentUser = matched;
    if (!matched.isAdmin) {
      AppData.I.saveProfile(matched.name, AppData.I.style);
    }
    return null;
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedName.length < 3) return 'Nama minimal 3 karakter.';
    if (!_isValidEmail(normalizedEmail)) return 'Format email tidak valid.';
    if (password.length < 6) return 'Kata sandi minimal 6 karakter.';

    await Future.delayed(const Duration(milliseconds: 450));
    final exists = _users.any((u) => u.email.toLowerCase() == normalizedEmail);
    if (exists) return 'Email sudah terdaftar. Silakan masuk.';

    final newUser = UserAccount(
      name: normalizedName,
      email: normalizedEmail,
      password: password,
      role: 'user',
    );
    _users.add(newUser);
    _currentUser = newUser;
    AppData.I.saveProfile(newUser.name, AppData.I.style);
    return null;
  }

  void logout() {
    _currentUser = null;
  }
}
