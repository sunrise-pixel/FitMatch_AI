import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'portal_api.dart';
import 'portal_widgets.dart';

class PartnerPortal extends StatefulWidget {
  const PartnerPortal({super.key, required this.api, required this.onLogout});

  final PortalApi api;
  final Future<void> Function() onLogout;

  @override
  State<PartnerPortal> createState() => _PartnerPortalState();
}

class _PartnerPortalState extends State<PartnerPortal> {
  int _selected = 0;

  static const _labels = [
    'Ringkasan',
    'Produk',
    'Pesanan',
    'Penjualan',
    'Toko',
  ];
  static const _icons = [
    Icons.space_dashboard_outlined,
    Icons.inventory_2_outlined,
    Icons.receipt_long_outlined,
    Icons.query_stats_outlined,
    Icons.storefront_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      _PartnerOverview(api: widget.api),
      _PartnerProductsPage(api: widget.api),
      _PartnerOrdersPage(api: widget.api),
      _PartnerSalesPage(api: widget.api),
      _PartnerStorePage(api: widget.api),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FitMatch Mitra',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 760) {
            return IndexedStack(index: _selected, children: pages);
          }
          return Row(
            children: [
              NavigationRail(
                selectedIndex: _selected,
                onDestinationSelected: (value) =>
                    setState(() => _selected = value),
                labelType: NavigationRailLabelType.all,
                destinations: List.generate(
                  _labels.length,
                  (index) => NavigationRailDestination(
                    icon: Icon(_icons[index]),
                    label: Text(_labels[index]),
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: IndexedStack(index: _selected, children: pages)),
            ],
          );
        },
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width < 760
          ? NavigationBar(
              selectedIndex: _selected,
              onDestinationSelected: (value) =>
                  setState(() => _selected = value),
              destinations: List.generate(
                _labels.length,
                (index) => NavigationDestination(
                  icon: Icon(_icons[index]),
                  label: _labels[index],
                ),
              ),
            )
          : null,
    );
  }
}

class _PartnerOverview extends StatefulWidget {
  const _PartnerOverview({required this.api});
  final PortalApi api;

  @override
  State<_PartnerOverview> createState() => _PartnerOverviewState();
}

class _PartnerOverviewState extends State<_PartnerOverview> {
  Map<String, dynamic>? _sales;
  Map<String, dynamic>? _user;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final values = await Future.wait([
        widget.api.get('/partner/sales'),
        widget.api.get('/partner/profile'),
      ]);
      if (!mounted) return;
      setState(() {
        _sales = values[0];
        _user = values[1];
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = _user?['store'] is Map
        ? Map<String, dynamic>.from(_user!['store'] as Map)
        : <String, dynamic>{};
    final lines =
        _sales == null ? <Map<String, dynamic>>[] : portalRecords(_sales!);
    final recent = lines.take(5).toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PortalSectionTitle(
          'Selamat datang, ${portalText(store['name'], 'Mitra')}',
          subtitle: 'Pantau toko dan pesananmu dalam satu tempat.',
        ),
        if (_error != null) ...[
          _PartnerError(text: _error!, onRetry: _load),
          const SizedBox(height: 16),
        ],
        if (_sales == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 900
                  ? 4
                  : constraints.maxWidth > 520
                      ? 2
                      : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: columns == 1 ? 2.4 : 1.65,
                children: [
                  PortalStatCard(
                    title: 'Pesanan',
                    value: '${_sales!['totalOrders'] ?? 0}',
                    icon: Icons.receipt_long_outlined,
                  ),
                  PortalStatCard(
                    title: 'Pesanan dibayar',
                    value: '${_sales!['paidOrders'] ?? 0}',
                    icon: Icons.verified_outlined,
                  ),
                  PortalStatCard(
                    title: 'Penjualan kotor',
                    value: 'Rp${portalMoney(_sales!['grossSales'])}',
                    icon: Icons.payments_outlined,
                  ),
                  PortalStatCard(
                    title: 'Status toko',
                    value: 'Aktif',
                    icon: Icons.storefront_outlined,
                    detail: portalText(_user?['email']),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 26),
          const PortalSectionTitle('Aktivitas pesanan terbaru'),
          if (recent.isEmpty)
            const PortalEmptyState(
              title: 'Belum ada pesanan',
              detail: 'Pesanan produk tokomu akan muncul di halaman ini.',
            )
          else
            ...recent.map(
              (line) => Card(
                color: Colors.white,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFE8DC),
                    child:
                        Icon(Icons.shopping_bag_outlined, color: portalAccent),
                  ),
                  title: Text(portalText(line['title'])),
                  subtitle: Text(
                    '${portalDate(line['createdAt'])}  •  ${portalText(line['status'])}',
                  ),
                  trailing: Text(
                    'Rp${portalMoney(line['total'])}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _PartnerStorePage extends StatefulWidget {
  const _PartnerStorePage({required this.api});
  final PortalApi api;

  @override
  State<_PartnerStorePage> createState() => _PartnerStorePageState();
}

class _PartnerStorePageState extends State<_PartnerStorePage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final result = await widget.api.get('/partner/profile');
      final store = Map<String, dynamic>.from(result['store'] as Map);
      _name.text = portalText(store['name'], '');
      _description.text = portalText(store['description'], '');
      _phone.text = portalText(store['phone'], '');
      _address.text = portalText(store['address'], '');
      if (mounted) setState(() => _error = null);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.api.patch(
        '/partner/profile',
        body: {
          'storeName': _name.text,
          'storeDescription': _description.text,
          'storePhone': _phone.text,
          'storeAddress': _address.text,
        },
      );
      if (mounted) portalMessage(context, 'Informasi toko berhasil disimpan.');
    } catch (error) {
      if (mounted) {
        portalMessage(
          context,
          error.toString().replaceFirst('Exception: ', ''),
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const PortalSectionTitle(
            'Informasi toko',
            subtitle:
                'Profil ini digunakan untuk mengenali tokomu di ekosistem FitMatch.',
          ),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            _PartnerError(text: _error!, onRetry: _load)
          else
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _name,
                        decoration:
                            const InputDecoration(labelText: 'Nama toko'),
                        validator: (value) => (value?.trim().length ?? 0) < 3
                            ? 'Nama toko minimal 3 karakter.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _description,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                            labelText: 'Deskripsi bisnis'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                            labelText: 'Nomor kontak toko'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _address,
                        minLines: 2,
                        maxLines: 3,
                        decoration:
                            const InputDecoration(labelText: 'Alamat toko'),
                      ),
                      const SizedBox(height: 18),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: const Icon(Icons.save_outlined),
                          label:
                              Text(_saving ? 'Menyimpan...' : 'Simpan profil'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
}

class _PartnerProductsPage extends StatefulWidget {
  const _PartnerProductsPage({required this.api});
  final PortalApi api;

  @override
  State<_PartnerProductsPage> createState() => _PartnerProductsPageState();
}

class _PartnerProductsPageState extends State<_PartnerProductsPage> {
  List<Map<String, dynamic>> _products = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final result = await widget.api.get('/partner/products');
      if (!mounted) return;
      setState(() {
        _products = portalRecords(result);
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _editProduct([Map<String, dynamic>? product]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ProductEditor(api: widget.api, product: product),
    );
    if (saved == true) {
      await _load();
      if (mounted) {
        portalMessage(
          context,
          product == null
              ? 'Produk berhasil ditambahkan.'
              : 'Produk diperbarui.',
        );
      }
    }
  }

  Future<void> _deleteProduct(Map<String, dynamic> product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text(
            'Produk "${portalText(product['title'])}" akan dihapus dari katalog.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.delete('/partner/products/${product['id']}');
      await _load();
      if (mounted) portalMessage(context, 'Produk berhasil dihapus.');
    } catch (error) {
      if (mounted) {
        portalMessage(
          context,
          error.toString().replaceFirst('Exception: ', ''),
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              const Expanded(
                child: PortalSectionTitle(
                  'Katalog produk',
                  subtitle:
                      'Perubahan tersimpan di backend dan terlihat di aplikasi User.',
                ),
              ),
              FilledButton.icon(
                onPressed: () => _editProduct(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah produk'),
              ),
            ],
          ),
          if (_error != null) _PartnerError(text: _error!, onRetry: _load),
          if (_loading)
            const Center(
                child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ))
          else if (_products.isEmpty)
            const PortalEmptyState(
              title: 'Belum ada produk',
              detail: 'Tambahkan produk untuk menampilkannya ke katalog User.',
            )
          else
            ..._products.map(
              (product) => Card(
                color: Colors.white,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 58,
                      height: 58,
                      child: Image.network(
                        widget.api.resolveImageUrl(
                          portalText(product['primaryImage'], ''),
                        ),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(
                          color: Color(0xFFFFE8DC),
                          child: Icon(Icons.checkroom, color: portalAccent),
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    portalText(product['title']),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${portalText(product['category'])}  •  Stok ${product['stock'] ?? 0}  •  Rp${portalMoney(product['price'])}',
                  ),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        tooltip: 'Edit produk',
                        onPressed: () => _editProduct(product),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Hapus produk',
                        onPressed: () => _deleteProduct(product),
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
}

class _ProductEditor extends StatefulWidget {
  const _ProductEditor({required this.api, this.product});
  final PortalApi api;
  final Map<String, dynamic>? product;

  @override
  State<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<_ProductEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _category;
  late final TextEditingController _occasion;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  Uint8List? _primaryBytes;
  Uint8List? _secondaryBytes;
  String? _primaryName;
  String? _secondaryName;
  String _primaryUrl = '';
  String _secondaryUrl = '';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _title = TextEditingController(text: product?['title']?.toString() ?? '');
    _description =
        TextEditingController(text: product?['subtitle']?.toString() ?? '');
    _category = TextEditingController(
        text: product?['category']?.toString() ?? 'Casual');
    _occasion = TextEditingController(
        text: product?['occasion']?.toString() ?? 'Kuliah');
    _price = TextEditingController(text: product?['price']?.toString() ?? '');
    _stock = TextEditingController(text: product?['stock']?.toString() ?? '0');
    _primaryUrl = widget.api.resolveImageUrl(
      product?['primaryImage']?.toString() ?? '',
    );
    _secondaryUrl = widget.api.resolveImageUrl(
      product?['secondaryImage']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _category.dispose();
    _occasion.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(bool primary) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        imageQuality: 85,
      );
      if (file == null) return;
      final extension = file.name.split('.').last.toLowerCase();
      if (!const ['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
        throw const FormatException(
            'Pilih foto berformat JPEG, PNG, atau WebP.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Ukuran foto maksimal 5 MB.');
      }
      setState(() {
        if (primary) {
          _primaryBytes = bytes;
          _primaryName = file.name;
        } else {
          _secondaryBytes = bytes;
          _secondaryName = file.name;
        }
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('FormatException: ', ''),
        );
      }
    }
  }

  Future<String> _upload(
    Uint8List bytes,
    String filename,
  ) {
    final extension = filename.split('.').last.toLowerCase();
    final mime = extension == 'png'
        ? 'image/png'
        : extension == 'webp'
            ? 'image/webp'
            : 'image/jpeg';
    return widget.api.uploadImage(bytes, mime);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_primaryBytes == null && _primaryUrl.isEmpty) {
      setState(() => _error = 'Foto utama wajib dipilih.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final primary = _primaryBytes == null
          ? _primaryUrl
          : await _upload(_primaryBytes!, _primaryName!);
      final secondary = _secondaryBytes == null
          ? _secondaryUrl.isEmpty
              ? primary
              : _secondaryUrl
          : await _upload(_secondaryBytes!, _secondaryName!);
      final body = <String, dynamic>{
        'title': _title.text.trim(),
        'subtitle': _description.text.trim(),
        'category': _category.text.trim(),
        'occasion': _occasion.text.trim(),
        'price': int.parse(_price.text.trim()),
        'stock': int.parse(_stock.text.trim()),
        'tag': 'Mitra',
        'primaryImage': primary,
        'secondaryImage': secondary,
      };
      final id = widget.product?['id'];
      if (id == null) {
        await widget.api.post('/partner/products', body: body);
      } else {
        await widget.api.patch('/partner/products/$id', body: body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Widget _photoPicker({
    required bool primary,
    required Uint8List? bytes,
    required String url,
    required String? name,
  }) {
    final image = bytes != null
        ? Image.memory(bytes, fit: BoxFit.cover)
        : url.isNotEmpty
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
              )
            : const Icon(Icons.add_photo_alternate_outlined, size: 34);
    return Expanded(
      child: InkWell(
        onTap: _saving ? null : () => _pickPhoto(primary),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 150,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: portalBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE7E2DC)),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              image,
              Align(
                alignment: Alignment.bottomCenter,
                child: ColoredBox(
                  color: Colors.black54,
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Text(
                      name ??
                          (primary ? 'Foto utama *' : 'Foto kedua (opsional)'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.product == null ? 'Tambah produk' : 'Edit produk'),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      _photoPicker(
                        primary: true,
                        bytes: _primaryBytes,
                        url: _primaryUrl,
                        name: _primaryName,
                      ),
                      const SizedBox(width: 12),
                      _photoPicker(
                        primary: false,
                        bytes: _secondaryBytes,
                        url: _secondaryUrl,
                        name: _secondaryName,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(labelText: 'Nama produk'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama produk wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _description,
                    decoration: const InputDecoration(labelText: 'Deskripsi'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _category,
                          decoration:
                              const InputDecoration(labelText: 'Kategori'),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Kategori wajib diisi.'
                                  : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _occasion,
                          decoration:
                              const InputDecoration(labelText: 'Kesempatan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Harga (Rp)'),
                          validator: (value) {
                            final price = int.tryParse(value ?? '');
                            return price == null || price <= 0
                                ? 'Harga harus lebih dari 0.'
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _stock,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stok'),
                          validator: (value) {
                            final stock = int.tryParse(value ?? '');
                            return stock == null || stock < 0
                                ? 'Stok tidak valid.'
                                : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _error!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Simpan produk'),
          ),
        ],
      );
}

class _PartnerOrdersPage extends StatefulWidget {
  const _PartnerOrdersPage({required this.api});
  final PortalApi api;

  @override
  State<_PartnerOrdersPage> createState() => _PartnerOrdersPageState();
}

class _PartnerOrdersPageState extends State<_PartnerOrdersPage> {
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final result = await widget.api.get('/partner/orders');
      if (!mounted) return;
      setState(() {
        _orders = portalRecords(result);
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _markPacked(
    String orderId,
    String itemId,
  ) async {
    try {
      await widget.api.patch(
        '/partner/orders/$orderId/items/$itemId/status',
        body: {'status': 'Dikemas'},
      );
      await _load();
      if (mounted) portalMessage(context, 'Produk pesanan ditandai dikemas.');
    } catch (error) {
      if (mounted) {
        portalMessage(
          context,
          error.toString().replaceFirst('Exception: ', ''),
          error: true,
        );
      }
    }
  }

  Future<void> _shipItem(String orderId, String itemId) async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => const _ShipmentForm(),
    );
    if (result == null) return;
    try {
      await widget.api.patch(
        '/partner/orders/$orderId/items/$itemId/status',
        body: {
          'status': 'Dikirim',
          'carrierCode': result.$1,
          'resiNumber': result.$2,
        },
      );
      await _load();
      if (mounted) portalMessage(context, 'Informasi pengiriman disimpan.');
    } catch (error) {
      if (mounted) {
        portalMessage(
          context,
          error.toString().replaceFirst('Exception: ', ''),
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const PortalSectionTitle(
            'Pesanan User',
            subtitle: 'Pesanan tampil setelah pembayaran dikonfirmasi backend.',
          ),
          if (_error != null) _PartnerError(text: _error!, onRetry: _load),
          if (_loading)
            const Center(
                child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ))
          else if (_orders.isEmpty)
            const PortalEmptyState(
              title: 'Belum ada pesanan',
              detail: 'Pesanan untuk produk tokomu akan tampil di sini.',
            )
          else
            ..._orders.map((order) {
              final orderItems = order['items'] is List
                  ? (order['items'] as List)
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              final customer = order['customer'] is Map
                  ? Map<String, dynamic>.from(order['customer'] as Map)
                  : <String, dynamic>{};
              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Text(
                            '${portalText(order['id'])}  •  ${portalDate(order['createdAt'])}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Pembayaran: ${portalText(order['paymentStatus'])}',
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Pembeli: ${portalText(customer['name'])}'),
                      Text('Total tokomu: Rp${portalMoney(order['total'])}'),
                      const Divider(height: 24),
                      ...orderItems.map((item) {
                        final status = portalText(
                          item['fulfillmentStatus'],
                          portalText(order['status']),
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.checkroom_outlined, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${portalText(item['title'])}  × ${item['quantity'] ?? 1}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'Rp${portalMoney((item['price'] as num? ?? 0) * ((item['quantity'] as num?)?.toInt() ?? 1))}  •  $status',
                                      style: const TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (status == 'Dibayar')
                                OutlinedButton(
                                  onPressed: () => _markPacked(
                                    order['id'].toString(),
                                    item['itemId'].toString(),
                                  ),
                                  child: const Text('Kemas'),
                                )
                              else if (status == 'Dikemas')
                                FilledButton.tonal(
                                  onPressed: () => _shipItem(
                                    order['id'].toString(),
                                    item['itemId'].toString(),
                                  ),
                                  child: const Text('Kirim'),
                                )
                              else if (status == 'Dikirim')
                                const Chip(
                                  avatar: Icon(Icons.local_shipping_outlined),
                                  label: Text('Dikirim'),
                                ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            }),
        ],
      );
}

class _ShipmentForm extends StatefulWidget {
  const _ShipmentForm();

  @override
  State<_ShipmentForm> createState() => _ShipmentFormState();
}

class _ShipmentFormState extends State<_ShipmentForm> {
  final _resi = TextEditingController();
  String _carrier = 'jnt';
  String? _error;

  @override
  void dispose() {
    _resi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Informasi pengiriman'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _carrier,
                decoration: const InputDecoration(labelText: 'Kurir'),
                items: const [
                  DropdownMenuItem(value: 'jnt', child: Text('J&T Express')),
                  DropdownMenuItem(value: 'jne', child: Text('JNE')),
                  DropdownMenuItem(value: 'sicepat', child: Text('SiCepat')),
                  DropdownMenuItem(value: 'anteraja', child: Text('AnterAja')),
                  DropdownMenuItem(value: 'pos', child: Text('Pos Indonesia')),
                  DropdownMenuItem(value: 'tiki', child: Text('TIKI')),
                ],
                onChanged: (value) => setState(() => _carrier = value ?? 'jnt'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _resi,
                decoration: const InputDecoration(labelText: 'Nomor resi/AWB'),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Colors.red.shade700),
                  ),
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
            onPressed: () {
              if (_resi.text.trim().length < 5) {
                setState(() => _error = 'Nomor resi minimal 5 karakter.');
                return;
              }
              Navigator.pop(context, (_carrier, _resi.text.trim()));
            },
            child: const Text('Simpan'),
          ),
        ],
      );
}

class _PartnerSalesPage extends StatefulWidget {
  const _PartnerSalesPage({required this.api});
  final PortalApi api;

  @override
  State<_PartnerSalesPage> createState() => _PartnerSalesPageState();
}

class _PartnerSalesPageState extends State<_PartnerSalesPage> {
  Map<String, dynamic>? _sales;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await widget.api.get('/partner/sales');
      if (mounted) {
        setState(() {
          _sales = result;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines =
        _sales == null ? <Map<String, dynamic>>[] : portalRecords(_sales!);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const PortalSectionTitle(
          'Laporan penjualan',
          subtitle:
              'Ringkasan hanya menghitung pesanan yang pembayarannya terverifikasi.',
        ),
        if (_error != null) _PartnerError(text: _error!, onRetry: _load),
        if (_sales == null && _error == null)
          const Center(child: CircularProgressIndicator())
        else if (_sales != null) ...[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 230,
                child: PortalStatCard(
                  title: 'Pesanan',
                  value: '${_sales!['totalOrders'] ?? 0}',
                  icon: Icons.receipt_long_outlined,
                ),
              ),
              SizedBox(
                width: 230,
                child: PortalStatCard(
                  title: 'Pesanan dibayar',
                  value: '${_sales!['paidOrders'] ?? 0}',
                  icon: Icons.verified_outlined,
                ),
              ),
              SizedBox(
                width: 280,
                child: PortalStatCard(
                  title: 'Penjualan kotor',
                  value: 'Rp${portalMoney(_sales!['grossSales'])}',
                  icon: Icons.payments_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (lines.isEmpty)
            const PortalEmptyState(title: 'Belum ada transaksi')
          else
            ...lines.map(
              (line) => Card(
                color: Colors.white,
                child: ListTile(
                  title: Text(portalText(line['title'])),
                  subtitle: Text(
                    '${portalDate(line['createdAt'])}  •  ${portalText(line['status'])}  •  ${line['quantity'] ?? 1} item',
                  ),
                  trailing: Text(
                    'Rp${portalMoney(line['total'])}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _PartnerError extends StatelessWidget {
  const _PartnerError({required this.text, required this.onRetry});

  final String text;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEFEA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(child: Text(text)),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      );
}
