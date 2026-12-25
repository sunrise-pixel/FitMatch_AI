import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/services/app_data.dart';
import '../../data/country_names.dart';
import '../../data/services/auth_service.dart';
import '../../main.dart';
import '../web/web_home_page.dart';
import '../auth/login_screen.dart';
import 'address_book_page.dart';
import '../security/account_security_page.dart';
import '../transaction/transaction_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final data = AppData.I;
  String style = AppData.I.style;
  String _bio = '';
  String _website = '';
  bool _privateAccount = false;
  final ImagePicker _imagePicker = ImagePicker();

  String get _email =>
      AuthService.instance.currentUser?.email ?? 'demo@fitmatch.ai';

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: data,
        builder: (_, __) => Scaffold(
          backgroundColor: cream,
          appBar: AppBar(
            title: const Text(
              'Profil & Pengaturan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            actions: [
              IconButton(
                tooltip: 'Bantuan',
                onPressed: () => _showInfo(
                  'FitMatch AI',
                  'Asisten fashion personal untuk membantumu menemukan gaya yang cocok.',
                ),
                icon: const Icon(Icons.auto_awesome, color: orange, size: 20),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                children: [
                  _profileHeader(),
                  const SizedBox(height: 12),
                  _profileLink(
                    Icons.notes_rounded,
                    'Bio',
                    _bio.isEmpty ? 'Tambahkan Bio di Profil' : _bio,
                    () async {
                      final value = await _editShortText(
                        title: 'Bio profil',
                        initialValue: _bio,
                        hint: 'Ceritakan sedikit tentang gayamu',
                      );
                      if (value != null) setState(() => _bio = value);
                    },
                  ),
                  _profileLink(
                    Icons.language_rounded,
                    'Situs Web',
                    _website.isEmpty
                        ? 'Tambahkan tautan media sosial'
                        : _website,
                    () async {
                      final value = await _editShortText(
                        title: 'Situs web',
                        initialValue: _website,
                        hint: 'https://',
                      );
                      if (value != null) setState(() => _website = value);
                    },
                  ),
                  _privacyTile(),
                  const SizedBox(height: 16),
                  _sectionHeading(
                    'Aktivitas Saya',
                    trailing: TextButton(
                      onPressed: () => _showInfo(
                        'Aktivitas Saya',
                        'Jelajahi toko, koleksi, lemari, dan fitur styling FitMatch AI.',
                      ),
                      child: const Text('Lihat Semua'),
                    ),
                  ),
                  _activityGrid(),
                  const SizedBox(height: 16),
                  _settingsSection(
                    'Pengaturan Akun & Preferensi',
                    [
                      _SettingEntry(
                        Icons.shield_outlined,
                        'Keamanan & Akun',
                        onTap: () => _openPage(const AccountSecurityPage()),
                      ),
                      _SettingEntry(
                        Icons.location_on_outlined,
                        'Alamat Saya',
                        onTap: () => _openPage(const AddressBookPage()),
                      ),
                      _SettingEntry(
                        Icons.credit_card_outlined,
                        'Kartu / Rekening Bank',
                        onTap: () => _showInfo(
                          'Metode Pembayaran',
                          'Pilih metode pembayaran yang tersedia melalui Midtrans saat checkout.',
                        ),
                      ),
                      _SettingEntry(
                        Icons.notifications_none_rounded,
                        'Notifikasi',
                        onTap: _showNotificationSettings,
                      ),
                      _SettingEntry(
                        Icons.receipt_long_outlined,
                        'Info Pembelian',
                        onTap: () => _openPage(const TransactionPage()),
                      ),
                      _SettingEntry(
                        Icons.translate_rounded,
                        'Bahasa',
                        value: data.language,
                        onTap: () => _chooseValue(
                          title: 'Bahasa',
                          selected: data.language,
                          options: supportedLanguages,
                          searchable: true,
                          onSelected: data.setLanguage,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _settingsSection(
                    'Aplikasi Terhubung ke AI',
                    [
                      _SettingEntry(
                        Icons.auto_awesome_outlined,
                        'Asisten AI',
                        onTap: () => _openPage(const ChatPage()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _settingsSection(
                    'Layanan Pelanggan & Bantuan',
                    [
                      _SettingEntry(
                        Icons.help_outline_rounded,
                        'Pusat Bantuan / FAQ',
                        onTap: () => _showInfo(
                          'Pusat Bantuan / FAQ',
                          'Untuk bantuan akun, gaya, atau pesanan, hubungi tim FitMatch AI melalui menu Umpan Balik & Saran.',
                        ),
                      ),
                      _SettingEntry(
                        Icons.campaign_outlined,
                        'Pengumuman',
                        onTap: () => _showInfo(
                          'Pengumuman',
                          'Belum ada pengumuman baru.',
                        ),
                      ),
                      _SettingEntry(
                        Icons.feedback_outlined,
                        'Umpan Balik & Saran',
                        onTap: () => _showInfo(
                          'Umpan Balik & Saran',
                          'Pengiriman masukan belum terhubung ke layanan FitMatch AI.',
                        ),
                      ),
                      _SettingEntry(
                        Icons.policy_outlined,
                        'Syarat Layanan & Kebijakan Privasi',
                        onTap: () => _showInfo(
                          'Privasi & Layanan',
                          'Informasi akun digunakan untuk menyediakan layanan FitMatch AI dan pengalaman belanja yang relevan.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Ganti Akun / Keluar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: orange,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: orange.withValues(alpha: 0.25)),
                      minimumSize: const Size.fromHeight(42),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _profileHeader() => Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              button: true,
              label: 'Ubah foto profil',
              child: Tooltip(
                message: 'Ubah foto profil',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _pickProfilePhoto,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: peach,
                        foregroundColor: orange,
                        backgroundImage: data.profileImageBytes == null
                            ? null
                            : MemoryImage(data.profileImageBytes!),
                        child: data.profileImageBytes == null
                            ? Text(
                                _initials(data.name),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : null,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: orange,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(_email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: ink)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _badge(Icons.auto_awesome, 'Anggota FitMatch'),
                      _badge(Icons.checkroom_outlined,
                          'Gaya ${style.split(' ').first}'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            OutlinedButton(
              onPressed: _editProfile,
              style: OutlinedButton.styleFrom(
                foregroundColor: ink,
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: BorderSide(color: ink.withValues(alpha: 0.1)),
              ),
              child: const Text('Edit Profil', style: TextStyle(fontSize: 10)),
            ),
          ],
        ),
      );

  Future<void> _pickProfilePhoto() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (photo == null) return;

      final bytes = await photo.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto yang dipilih kosong.')),
          );
        }
        return;
      }

      if (!mounted) return;
      data.setProfileImage(bytes);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal membuka galeri: ${error.message ?? error.code}',
          ),
        ),
      );
    }
  }

  Widget _badge(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: peach.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: orange),
            const SizedBox(width: 3),
            Text(label, style: const TextStyle(fontSize: 9, color: ink)),
          ],
        ),
      );

  Widget _profileLink(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
          child: Row(
            children: [
              Icon(icon, size: 16, color: orange),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600)),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 10, color: Colors.black54)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 16, color: orange),
            ],
          ),
        ),
      );

  Widget _privacyTile() => Container(
        padding: const EdgeInsets.fromLTRB(9, 2, 4, 2),
        decoration: BoxDecoration(
          color: const Color(0xFFF2ECE5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline_rounded, size: 16, color: orange),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Mode Privat',
                      style:
                          TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  Text(
                    _privateAccount ? 'Akun privat' : 'Akun publik',
                    style: const TextStyle(fontSize: 10, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Switch(
              value: _privateAccount,
              activeThumbColor: orange,
              onChanged: (value) => setState(() => _privateAccount = value),
            ),
          ],
        ),
      );

  Widget _sectionHeading(String title, {Widget? trailing}) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: orange,
                  letterSpacing: 0.25,
                ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      );

  void _openPartnershipSheet() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const WebHomePage(),
      ),
    );
  }

  Widget _activityGrid() {
    final activities = <_ActivityItem>[
      _ActivityItem(Icons.handshake_outlined, 'Kemitraan', _openPartnershipSheet),
      _ActivityItem(Icons.favorite_border_rounded, 'Favorit Saya',
          () => _openPage(const ExplorePage())),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: activities.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 7,
        mainAxisExtent: 42,
      ),
      itemBuilder: (context, index) {
        final item = activities[index];
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(11),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              child: Row(
                children: [
                  Icon(item.icon, size: 15, color: orange),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      size: 14, color: Colors.black45),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _settingsSection(String title, List<_SettingEntry> entries) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(title),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                for (var index = 0; index < entries.length; index++) ...[
                  _settingTile(entries[index]),
                  if (index != entries.length - 1)
                    Divider(
                      height: 1,
                      indent: 34,
                      endIndent: 8,
                      color: ink.withValues(alpha: 0.06),
                    ),
                ],
              ],
            ),
          ),
        ],
      );

  Widget _settingTile(_SettingEntry entry) => InkWell(
        onTap: entry.onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 37,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: Row(
              children: [
                Icon(entry.icon, size: 15, color: orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: ink),
                  ),
                ),
                if (entry.value != null) ...[
                  const SizedBox(width: 4),
                  Text(entry.value!,
                      style: const TextStyle(fontSize: 9, color: orange)),
                ],
                const Icon(Icons.chevron_right,
                    size: 15, color: Colors.black45),
              ],
            ),
          ),
        ),
      );

  Future<void> _editProfile() async {
    final result = await showDialog<_ProfileEditResult>(
      context: context,
      builder: (_) => _ProfileEditDialog(
        name: data.name,
        style: style,
        styleOptions: _styleOptions,
      ),
    );
    if (result != null) {
      setState(() => style = result.style);
      data.saveProfile(result.name, result.style);
    }
  }

  Future<String?> _editShortText({
    required String title,
    required String initialValue,
    required String hint,
  }) async {
    final controller = TextEditingController(text: initialValue);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: hint),
          maxLines: title == 'Umpan Balik & Saran' ? 4 : 1,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: orange),
            onPressed: () {
              Navigator.pop(dialogContext, controller.text.trim());
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  static const _styleOptions = [
    'Casual & Minimalist',
    'Streetwear',
    'Formal',
    'Sporty',
    'Korean Style',
  ];

  Future<void> _chooseValue({
    required String title,
    required String selected,
    required List<String> options,
    bool searchable = false,
    required ValueChanged<String> onSelected,
  }) async {
    final value = await _chooseOption(
      title: title,
      selected: selected,
      options: options,
      searchable: searchable,
    );
    if (value != null) onSelected(value);
  }

  Future<String?> _chooseOption({
    required String title,
    required String selected,
    required List<String> options,
    bool searchable = false,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: searchable,
      builder: (sheetContext) => searchable
          ? _SearchableOptionPicker(
              title: title,
              selected: selected,
              options: options,
            )
          : SafeArea(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  for (final option in options)
                    ListTile(
                      title: Text(option),
                      trailing: option == selected
                          ? const Icon(Icons.check, color: orange)
                          : null,
                      onTap: () => Navigator.pop(sheetContext, option),
                    ),
                ],
              ),
            ),
    );
  }

  Future<void> _showNotificationSettings() => showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Notifikasi'),
            content: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: data.notifications,
              activeThumbColor: orange,
              title: const Text('Pengingat dan rekomendasi outfit'),
              onChanged: (value) {
                data.setNotifications(value);
                setDialogState(() {});
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Selesai'),
              ),
            ],
          ),
        ),
      );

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

  void _openPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _logout() async {
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

class _SettingEntry {
  const _SettingEntry(
    this.icon,
    this.title, {
    this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;
}

class _ActivityItem {
  const _ActivityItem(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _ProfileEditResult {
  const _ProfileEditResult(this.name, this.style);

  final String name;
  final String style;
}

class _ProfileEditDialog extends StatefulWidget {
  const _ProfileEditDialog({
    required this.name,
    required this.style,
    required this.styleOptions,
  });

  final String name;
  final String style;
  final List<String> styleOptions;

  @override
  State<_ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<_ProfileEditDialog> {
  late final TextEditingController _nameController =
      TextEditingController(text: widget.name);
  late String _style = widget.style;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Edit Profil'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _style,
                decoration: const InputDecoration(labelText: 'Preferensi gaya'),
                items: widget.styleOptions
                    .map((option) => DropdownMenuItem(
                          value: option,
                          child: Text(option),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _style = value);
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: orange),
            onPressed: () => Navigator.pop(
              context,
              _ProfileEditResult(_nameController.text, _style),
            ),
            child: const Text('Simpan'),
          ),
        ],
      );
}

class _SearchableOptionPicker extends StatefulWidget {
  const _SearchableOptionPicker({
    required this.title,
    required this.selected,
    required this.options,
  });

  final String title;
  final String selected;
  final List<String> options;

  @override
  State<_SearchableOptionPicker> createState() =>
      _SearchableOptionPickerState();
}

class _SearchableOptionPickerState extends State<_SearchableOptionPicker> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filteredOptions = widget.options
        .where((option) => option.toLowerCase().contains(query))
        .toList()
      ..sort();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  widget.title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Cari negara',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filteredOptions.isEmpty
                    ? const Center(child: Text('Negara tidak ditemukan'))
                    : ListView.builder(
                        itemCount: filteredOptions.length,
                        itemBuilder: (context, index) {
                          final option = filteredOptions[index];
                          return ListTile(
                            title: Text(option),
                            trailing: option == widget.selected
                                ? const Icon(Icons.check, color: orange)
                                : null,
                            onTap: () => Navigator.pop(context, option),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
