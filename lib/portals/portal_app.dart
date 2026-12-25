import 'package:flutter/material.dart';

import 'developer_portal.dart';
import 'partner_portal.dart';
import 'portal_api.dart';
import 'portal_widgets.dart';

class PortalApp extends StatefulWidget {
  const PortalApp({super.key, required this.role});

  final String role;

  @override
  State<PortalApp> createState() => _PortalAppState();
}

class _PortalAppState extends State<PortalApp> {
  late final PortalApi _api = PortalApi(role: widget.role);
  bool _checkingSession = true;
  bool _signedIn = false;
  String? _sessionNotice;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    if (_api.token == null) {
      if (mounted) setState(() => _checkingSession = false);
      return;
    }
    try {
      await _api.get('/auth/me');
      if (mounted) setState(() => _signedIn = true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _sessionNotice =
              'Sesi tersimpan belum dapat diverifikasi: ${error.toString().replaceFirst('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) setState(() => _checkingSession = false);
    }
  }

  void _onSignedIn() {
    setState(() => _signedIn = true);
  }

  Future<void> _logout() async {
    try {
      await _api.logout();
    } catch (error) {
      if (mounted) {
        setState(
          () => _sessionNotice =
              'Sesi lokal dihapus, tetapi server tidak merespons saat logout: ${error.toString().replaceFirst('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) setState(() => _signedIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPartner = widget.role == 'partner';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: isPartner ? 'FitMatch Mitra' : 'FitMatch Developer',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: portalAccent,
          surface: portalBackground,
        ),
        scaffoldBackgroundColor: portalBackground,
        appBarTheme: const AppBarTheme(
          backgroundColor: portalBackground,
          foregroundColor: portalInk,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE7E2DC)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE7E2DC)),
          ),
        ),
      ),
      home: _checkingSession
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _signedIn
              ? isPartner
                  ? PartnerPortal(api: _api, onLogout: _logout)
                  : DeveloperPortal(api: _api, onLogout: _logout)
              : PortalLoginPage(
                  api: _api,
                  isPartner: isPartner,
                  onSignedIn: _onSignedIn,
                  initialNotice: _sessionNotice,
                ),
    );
  }
}

class PortalLoginPage extends StatefulWidget {
  const PortalLoginPage({
    super.key,
    required this.api,
    required this.isPartner,
    required this.onSignedIn,
    this.initialNotice,
  });

  final PortalApi api;
  final bool isPartner;
  final VoidCallback onSignedIn;
  final String? initialNotice;

  @override
  State<PortalLoginPage> createState() => _PortalLoginPageState();
}

class _PortalLoginPageState extends State<PortalLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _storeController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _registering = false;
  bool _loading = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _notice = widget.initialNotice;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _storeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _notice = null;
    });
    try {
      if (_registering) {
        await widget.api.registerPartner(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          storeName: _storeController.text,
        );
        setState(() {
          _registering = false;
          _notice =
              'Pendaftaran terkirim. Akun dapat digunakan setelah disetujui Developer.';
          _passwordController.clear();
        });
      } else {
        await widget.api.login(_emailController.text, _passwordController.text);
        widget.onSignedIn();
      }
    } catch (error) {
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPartner = widget.isPartner;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
                side: const BorderSide(color: Color(0xFFE9E3DD)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: portalAccent.withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          isPartner
                              ? Icons.storefront_outlined
                              : Icons.admin_panel_settings_outlined,
                          color: portalAccent,
                          size: 29,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        isPartner
                            ? (_registering
                                ? 'Daftar sebagai Mitra'
                                : 'Portal Mitra')
                            : 'Developer Console',
                        style: const TextStyle(
                          color: portalInk,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        isPartner
                            ? 'Kelola katalog, pesanan, dan performa tokomu.'
                            : 'Masuk menggunakan akun admin backend yang sudah dikonfigurasi.',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 24),
                      if (_registering) ...[
                        TextFormField(
                          controller: _nameController,
                          decoration:
                              const InputDecoration(labelText: 'Nama pemilik'),
                          validator: (value) => (value?.trim().length ?? 0) < 3
                              ? 'Nama minimal 3 karakter.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _storeController,
                          decoration:
                              const InputDecoration(labelText: 'Nama toko'),
                          validator: (value) => (value?.trim().length ?? 0) < 3
                              ? 'Nama toko minimal 3 karakter.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (value) =>
                            value == null || !value.contains('@')
                                ? 'Masukkan email yang valid.'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
                          helperText:
                              _registering ? 'Minimal 8 karakter.' : null,
                        ),
                        validator: (value) =>
                            (value?.length ?? 0) < (_registering ? 8 : 1)
                                ? _registering
                                    ? 'Kata sandi minimal 8 karakter.'
                                    : 'Kata sandi wajib diisi.'
                                : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        _MessageBox(text: _error!, isError: true),
                      ],
                      if (_notice != null) ...[
                        const SizedBox(height: 14),
                        _MessageBox(text: _notice!, isError: false),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _loading ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: portalInk,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _registering ? 'Kirim Pendaftaran' : 'Masuk',
                              ),
                      ),
                      if (isPartner) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => setState(() {
                                    _registering = !_registering;
                                    _error = null;
                                    _notice = null;
                                  }),
                          child: Text(
                            _registering
                                ? 'Sudah punya akun? Masuk'
                                : 'Belum terdaftar? Daftar sebagai Mitra',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({required this.text, required this.isError});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? Colors.red.shade700 : Colors.green.shade800;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(color: color)),
    );
  }
}
