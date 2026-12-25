import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/services/app_data.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/firebase_auth_service.dart';

const _securityCream = Color(0xFFFFF8F2);
const _securityOrange = Color(0xFFB7471D);
const _securityInk = Color(0xFF292522);

class AccountSecurityPage extends StatefulWidget {
  const AccountSecurityPage({super.key});

  @override
  State<AccountSecurityPage> createState() => _AccountSecurityPageState();
}

class _AccountSecurityPageState extends State<AccountSecurityPage> {
  final data = AppData.I;

  String get _email =>
      FirebaseAuthService.currentUser?.email ??
      AuthService.instance.currentUser?.email ??
      'demo@fitmatch.ai';

  String get _username {
    final username = AuthService.instance.currentUser?.username ?? '';
    if (username.isNotEmpty) return username;
    final parts = data.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.toLowerCase());
    return parts.join('_');
  }

  String get _phoneNumber =>
      FirebaseAuthService.currentUser?.phoneNumber ??
      AuthService.instance.currentUser?.phoneNumber ??
      'Belum ditambahkan';

  String get _maskedEmail {
    final separator = _email.lastIndexOf('@');
    if (separator <= 0) return 'Email terdaftar';
    final localPart = _email.substring(0, separator);
    final domain = _email.substring(separator);
    if (localPart.length == 1) return '***$domain';
    return '${localPart[0]}***$domain';
  }

  String get _googleAccountStatus {
    final user = FirebaseAuthService.currentUser;
    final usesGoogle = user?.providerData
            .any((provider) => provider.providerId == 'google.com') ??
        false;
    if (!usesGoogle) return 'Belum terhubung';
    return user!.emailVerified ? 'Terhubung dan terverifikasi' : 'Terhubung';
  }

  String get _verificationDescription {
    if (_googleAccountStatus == 'Terhubung dan terverifikasi') {
      return 'Email telah diverifikasi melalui Google.';
    }
    if (_googleAccountStatus == 'Terhubung') {
      return 'Akun Google terhubung, tetapi email belum terverifikasi.';
    }
    return 'Akun Google belum terhubung.';
  }

  @override
  void initState() {
    super.initState();
    if (FirebaseAuthService.currentUser != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final error = await AuthService.instance.refreshFirebaseProfile();
        if (!mounted) return;
        setState(() {});
        if (error != null) _showMessage(error, isError: true);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _securityCream,
        appBar: AppBar(
          title: const Text(
            'Akun dan Keamanan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
              children: [
                _sectionLabel('AKUN'),
                _sectionCard([
                  _accountRow(
                    'Profil Saya',
                    onTap: _editProfile,
                  ),
                  _accountRow(
                    'Username',
                    value: _username,
                    onTap: _editUsername,
                  ),
                  _accountRow(
                    'No. Handphone',
                    value: _phoneNumber,
                    onTap: _editPhoneNumber,
                  ),
                  _accountRow(
                    'Email',
                    value: _maskedEmail,
                    onTap: _editEmail,
                  ),
                  _accountRow(
                    'Ganti Password',
                    onTap: () => _showInfo(
                      'Ganti Password',
                      'Penggantian password belum tersedia untuk akun demo ini.',
                    ),
                  ),
                  _accountRow(
                    'Passkey',
                    value: 'Belum disiapkan',
                    onTap: () => _showInfo(
                      'Passkey',
                      'Dukungan passkey belum tersedia di aplikasi ini.',
                    ),
                  ),
                  _biometricRow(),
                ]),
                const SizedBox(height: 20),
                _sectionLabel('KEAMANAN'),
                _sectionCard([
                  _descriptionRow(
                    'Metode Verifikasi',
                    _verificationDescription,
                    () => _showInfo(
                      'Metode Verifikasi',
                      'Status berdasarkan Firebase Authentication: $_verificationDescription',
                    ),
                  ),
                  _descriptionRow(
                    'Google Sign-In',
                    _googleAccountStatus,
                    () => _showInfo(
                      'Google Sign-In',
                      _googleAccountStatus == 'Belum terhubung'
                          ? 'Login Google belum dihubungkan pada akun ini.'
                          : 'Akun ini menggunakan Google melalui Firebase Authentication.',
                    ),
                  ),
                  _descriptionRow(
                    'Periksa Aktivitas Akun',
                    'Riwayat aktivitas akun belum tersedia.',
                    () => _showInfo(
                      'Aktivitas Akun',
                      'Backend belum menyediakan riwayat aktivitas akun.',
                    ),
                  ),
                  _descriptionRow(
                    'Riwayat Log In',
                    'Riwayat perangkat yang pernah digunakan belum tersedia.',
                    () => _showInfo(
                      'Riwayat Log In',
                      'Backend belum menyimpan riwayat login per perangkat.',
                    ),
                    showIndicator: true,
                  ),
                ]),
              ],
            ),
          ),
        ),
      );

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 9),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: _securityOrange,
          ),
        ),
      );

  Widget _sectionCard(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEFE6DF)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              children[index],
              if (index != children.length - 1)
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: Color(0xFFF0EAE5),
                ),
            ],
          ],
        ),
      );

  Widget _accountRow(
    String title, {
    String? value,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 50,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      color: _securityInk,
                    ),
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF77716D),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 5),
                const Icon(Icons.chevron_right,
                    size: 18, color: Color(0xFF99918B)),
              ],
            ),
          ),
        ),
      );

  Widget _biometricRow() => const Padding(
        padding: EdgeInsets.fromLTRB(14, 10, 10, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Verifikasi Sidik Jari',
                    style: TextStyle(fontSize: 13, color: _securityInk),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Verifikasi biometrik belum tersedia di aplikasi ini.',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF77716D),
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: false,
              onChanged: null,
              activeThumbColor: _securityOrange,
            ),
          ],
        ),
      );

  Widget _descriptionRow(
    String title,
    String description,
    VoidCallback onTap, {
    bool showIndicator = false,
  }) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _securityInk,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF77716D),
                      ),
                    ),
                  ],
                ),
              ),
              if (showIndicator)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE84C4C),
                    shape: BoxShape.circle,
                  ),
                ),
              const Icon(Icons.chevron_right,
                  size: 18, color: Color(0xFF99918B)),
            ],
          ),
        ),
      );

  Future<void> _editProfile() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _EditAccountNameDialog(initialName: data.name),
    );
    if (name != null) data.saveProfile(name, data.style);
  }

  Future<String?> _promptValue({
    required String title,
    required String label,
    required String initialValue,
    String? helperText,
    TextInputType keyboardType = TextInputType.text,
  }) async {
    final controller = TextEditingController(text: initialValue);
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              labelText: label,
              helperText: helperText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _securityOrange),
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _editUsername() async {
    final username = await _promptValue(
      title: 'Ubah username',
      label: 'Username',
      initialValue: _username,
      helperText: '3–30 karakter: huruf, angka, titik, atau garis bawah.',
    );
    if (username == null || username.isEmpty) return;

    final error = await AuthService.instance.updateUsername(username);
    if (!mounted) return;
    if (error != null) {
      _showMessage(error, isError: true);
      return;
    }
    setState(() {});
    _showMessage('Username berhasil diperbarui.');
  }

  Future<void> _editEmail() async {
    if (!FirebaseAuthService.isReady ||
        FirebaseAuthService.currentUser == null) {
      await _showInfo(
        'Ubah email',
        'Email hanya dapat diubah melalui Firebase Authentication setelah akun resmi terhubung. Konfigurasi client Firebase belum tersedia.',
      );
      return;
    }

    final email = await _promptValue(
      title: 'Ubah email',
      label: 'Alamat email baru',
      initialValue: _email,
      keyboardType: TextInputType.emailAddress,
    );
    if (email == null ||
        email.isEmpty ||
        email.toLowerCase() == _email.toLowerCase()) {
      return;
    }

    try {
      await FirebaseAuthService.requestEmailChange(email);
      if (!mounted) return;
      await _showInfo(
        'Verifikasi email',
        'Firebase mengirim tautan verifikasi ke $email. Email akun baru aktif setelah tautan dikonfirmasi. Buka kembali halaman ini setelah verifikasi agar backend menyinkronkan perubahan.',
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      _showMessage(
        error.message ??
            'Firebase gagal mengirim verifikasi email (${error.code}).',
        isError: true,
      );
    }
  }

  Future<void> _editPhoneNumber() async {
    if (!FirebaseAuthService.isReady ||
        FirebaseAuthService.currentUser == null) {
      await _showInfo(
        'Verifikasi nomor telepon',
        'Nomor telepon harus diverifikasi melalui Firebase Authentication. Hubungkan akun Firebase terlebih dahulu.',
      );
      return;
    }

    final phone = await _promptValue(
      title: 'Tambah nomor telepon',
      label: 'Nomor dengan kode negara',
      initialValue: '',
      helperText: 'Format internasional, contoh: +6281234567890',
      keyboardType: TextInputType.phone,
    );
    if (phone == null || phone.isEmpty) return;
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      _showMessage('Gunakan format internasional, misalnya +6281234567890.',
          isError: true);
      return;
    }

    try {
      await FirebaseAuthService.startPhoneVerification(phone);
      if (!mounted) return;

      final code = FirebaseAuthService.hasAutomaticPhoneCredential
          ? ''
          : await _promptValue(
              title: 'Verifikasi nomor',
              label: 'Kode SMS',
              initialValue: '',
              helperText: 'Masukkan kode yang dikirim Firebase.',
              keyboardType: TextInputType.number,
            );
      if (code == null) return;

      await FirebaseAuthService.confirmPhoneVerification(code);
      final syncError = await AuthService.instance.refreshFirebaseProfile();
      if (!mounted) return;
      if (syncError != null) {
        _showMessage(syncError, isError: true);
        return;
      }
      setState(() {});
      _showMessage('Nomor telepon berhasil diverifikasi.');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      _showMessage(
        error.message ?? 'Verifikasi telepon gagal (${error.code}).',
        isError: true,
      );
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : _securityOrange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showInfo(String title, String message) => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
}

class _EditAccountNameDialog extends StatefulWidget {
  const _EditAccountNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditAccountNameDialog> createState() => _EditAccountNameDialogState();
}

class _EditAccountNameDialogState extends State<_EditAccountNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Profil Saya'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama lengkap'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _securityOrange),
            onPressed: () => Navigator.pop(context, _controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      );
}
