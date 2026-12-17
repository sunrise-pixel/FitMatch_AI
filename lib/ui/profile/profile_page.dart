import 'package:flutter/material.dart';
import '../../main.dart';
import '../../data/services/app_data.dart';
import '../../data/services/auth_service.dart';
import '../auth/login_screen.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final data = AppData.I;
  late final name = TextEditingController(text: AppData.I.name);
  String style = AppData.I.style;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: data,
      builder: (_, __) => Scaffold(
          appBar: AppBar(title: const Text('Profil & Pengaturan')),
          body: ListView(padding: const EdgeInsets.all(20), children: [
            Center(
                child: Column(children: [
              CircleAvatar(
                  radius: 40,
                  backgroundColor: peach,
                  child: Text(_initials(data.name),
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: orange))),
              const SizedBox(height: 8),
              Text(data.name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900)),
              Text(
                  AuthService.instance.currentUser?.email ?? 'demo@fitmatch.ai',
                  style: const TextStyle(color: Colors.black54))
            ])),
            const SizedBox(height: 25),
            const Text('Informasi profil',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            TextField(
                controller: name,
                decoration: const InputDecoration(
                    labelText: 'Nama lengkap',
                    prefixIcon: Icon(Icons.person_outline),
                    filled: true)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
                initialValue: style,
                decoration: const InputDecoration(
                    labelText: 'Preferensi gaya',
                    filled: true,
                    prefixIcon: Icon(Icons.style)),
                items: [
                  'Casual & Minimalist',
                  'Streetwear',
                  'Formal',
                  'Sporty',
                  'Korean Style'
                ]
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => style = v ?? style)),
            const SizedBox(height: 12),
            FilledButton.icon(
                onPressed: () {
                  data.saveProfile(name.text, style);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Profil berhasil disimpan')));
                },
                icon: const Icon(Icons.save),
                label: const Text('Simpan perubahan'),
                style: FilledButton.styleFrom(backgroundColor: orange)),
            const SizedBox(height: 24),
            const Text('Pengaturan aplikasi',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: data.notifications,
                activeThumbColor: orange,
                title: const Text('Notifikasi'),
                subtitle: const Text('Pengingat dan rekomendasi outfit'),
                onChanged: (v) {
                  data.setNotifications(v);
                }),
            const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.info_outline),
                title: Text('Tentang FitMatch AI'),
                subtitle: Text('Personal fashion assistant')),
            const SizedBox(height: 15),
            OutlinedButton.icon(
                onPressed: () {
                  AuthService.instance.logout();
                  Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (r) => false);
                },
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text('Keluar akun',
                    style: TextStyle(color: Colors.red)))
          ])));
  String _initials(String n) {
    final p = n.trim().split(RegExp(r'\s+'));
    return p.length > 1
        ? '${p[0][0]}${p[1][0]}'.toUpperCase()
        : (p.isEmpty ? 'U' : p[0][0].toUpperCase());
  }
}
