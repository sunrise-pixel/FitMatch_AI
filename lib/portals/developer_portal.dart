import 'package:flutter/material.dart';

import 'portal_api.dart';
import 'portal_widgets.dart';

class DeveloperPortal extends StatefulWidget {
  const DeveloperPortal({super.key, required this.api, required this.onLogout});

  final PortalApi api;
  final Future<void> Function() onLogout;

  @override
  State<DeveloperPortal> createState() => _DeveloperPortalState();
}

class _DeveloperPortalState extends State<DeveloperPortal> {
  int _selected = 0;
  static const _labels = [
    'Dashboard',
    'Akun',
    'Mitra',
    'Produk',
    'Transaksi',
    'Sistem',
  ];
  static const _icons = [
    Icons.space_dashboard_outlined,
    Icons.people_outline,
    Icons.store_mall_directory_outlined,
    Icons.inventory_2_outlined,
    Icons.receipt_long_outlined,
    Icons.tune_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DeveloperOverview(api: widget.api),
      _DeveloperAccountsPage(api: widget.api),
      _DeveloperPartnersPage(api: widget.api),
      _DeveloperProductsPage(api: widget.api),
      _DeveloperOrdersPage(api: widget.api),
      _DeveloperSystemPage(api: widget.api),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FitMatch Developer',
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
          if (constraints.maxWidth < 800) {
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
      bottomNavigationBar: MediaQuery.sizeOf(context).width < 800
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

class _DeveloperOverview extends StatefulWidget {
  const _DeveloperOverview({required this.api});
  final PortalApi api;

  @override
  State<_DeveloperOverview> createState() => _DeveloperOverviewState();
}

class _DeveloperOverviewState extends State<_DeveloperOverview> {
  Map<String, dynamic>? _dashboard;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await widget.api.get('/admin/dashboard');
      if (mounted) {
        setState(() {
          _dashboard = result;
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
    final stats = _dashboard;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const PortalSectionTitle(
          'Ikhtisar platform',
          subtitle:
              'Pantau aktivitas User, Mitra, katalog, dan transaksi FitMatch AI.',
        ),
        if (_error != null) _DeveloperError(text: _error!, onRetry: _load),
        if (stats == null && _error == null)
          const Center(child: CircularProgressIndicator())
        else if (stats != null) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 1000
                  ? 4
                  : constraints.maxWidth > 560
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
                    title: 'Akun User',
                    value: '${stats['users'] ?? 0}',
                    icon: Icons.people_outline,
                  ),
                  PortalStatCard(
                    title: 'Akun Mitra',
                    value: '${stats['partners'] ?? 0}',
                    icon: Icons.storefront_outlined,
                  ),
                  PortalStatCard(
                    title: 'Menunggu persetujuan',
                    value: '${stats['pendingPartners'] ?? 0}',
                    icon: Icons.pending_actions_outlined,
                  ),
                  PortalStatCard(
                    title: 'Produk',
                    value: '${stats['products'] ?? 0}',
                    icon: Icons.inventory_2_outlined,
                  ),
                  PortalStatCard(
                    title: 'Transaksi',
                    value: '${stats['orders'] ?? 0}',
                    icon: Icons.receipt_long_outlined,
                  ),
                  PortalStatCard(
                    title: 'Pendapatan terverifikasi',
                    value: 'Rp${portalMoney(stats['revenue'])}',
                    icon: Icons.payments_outlined,
                  ),
                  PortalStatCard(
                    title: 'Laporan terbuka',
                    value: '${stats['openReports'] ?? 0}',
                    icon: Icons.flag_outlined,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 26),
          const PortalSectionTitle('Aktivitas terbaru'),
          if (stats['recentActivity'] is! List ||
              (stats['recentActivity'] as List).isEmpty)
            const PortalEmptyState(title: 'Belum ada aktivitas tercatat')
          else
            ...(stats['recentActivity'] as List).whereType<Map>().map((raw) {
              final item = Map<String, dynamic>.from(raw);
              return Card(
                color: Colors.white,
                child: ListTile(
                  leading: const Icon(Icons.bolt_outlined, color: portalAccent),
                  title: Text(portalText(item['action'])),
                  subtitle: Text(
                    '${portalText(item['actorRole'])}  •  ${portalText(item['target'])}',
                  ),
                  trailing: Text(portalDate(item['createdAt'])),
                ),
              );
            }),
        ],
      ],
    );
  }
}

class _DeveloperAccountsPage extends StatefulWidget {
  const _DeveloperAccountsPage({required this.api});
  final PortalApi api;

  @override
  State<_DeveloperAccountsPage> createState() => _DeveloperAccountsPageState();
}

class _DeveloperAccountsPageState extends State<_DeveloperAccountsPage> {
  List<Map<String, dynamic>> _users = [];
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
      final result = await widget.api.get('/admin/users');
      if (!mounted) return;
      setState(() {
        _users = portalRecords(result);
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

  Future<void> _setActive(Map<String, dynamic> user, bool active) async {
    try {
      await widget.api.patch(
        '/admin/users/${user['id']}/status',
        body: {'active': active},
      );
      await _load();
      if (mounted) portalMessage(context, 'Status akun diperbarui.');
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
            'Manajemen akun',
            subtitle:
                'Lihat User dan Mitra; akun yang dinonaktifkan tidak dapat menggunakan sesi aktif.',
          ),
          if (_error != null) _DeveloperError(text: _error!, onRetry: _load),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_users.isEmpty)
            const PortalEmptyState(title: 'Belum ada akun')
          else
            ..._users.map((user) {
              final isPartner = user['role'] == 'partner';
              final store = user['store'] is Map
                  ? Map<String, dynamic>.from(user['store'] as Map)
                  : <String, dynamic>{};
              return Card(
                color: Colors.white,
                child: SwitchListTile(
                  value: user['active'] != false,
                  onChanged: (value) => _setActive(user, value),
                  title: Text(
                    portalText(isPartner ? store['name'] : user['name']),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${portalText(user['email'])}  •  ${isPartner ? 'Mitra (${portalText(user['partnerStatus'])})' : 'User'}',
                  ),
                  secondary: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFFFFE8DC),
                        child: Icon(
                          isPartner
                              ? Icons.storefront_outlined
                              : Icons.person_outline,
                          color: portalAccent,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              );
            }),
        ],
      );
}

class _DeveloperPartnersPage extends StatefulWidget {
  const _DeveloperPartnersPage({required this.api});
  final PortalApi api;

  @override
  State<_DeveloperPartnersPage> createState() => _DeveloperPartnersPageState();
}

class _DeveloperPartnersPageState extends State<_DeveloperPartnersPage> {
  List<Map<String, dynamic>> _partners = [];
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
      final result = await widget.api.get('/admin/partners');
      if (!mounted) return;
      setState(() {
        _partners = portalRecords(result);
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

  Future<void> _decide(Map<String, dynamic> partner, String status) async {
    try {
      await widget.api.patch(
        '/admin/partners/${partner['id']}/status',
        body: {'status': status},
      );
      await _load();
      if (mounted) {
        portalMessage(
          context,
          status == 'approved'
              ? 'Mitra disetujui dan dapat login.'
              : 'Pendaftaran Mitra ditolak.',
        );
      }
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
            'Persetujuan Mitra',
            subtitle:
                'Mitra baru hanya dapat masuk dan menerbitkan produk setelah disetujui.',
          ),
          if (_error != null) _DeveloperError(text: _error!, onRetry: _load),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_partners.isEmpty)
            const PortalEmptyState(title: 'Belum ada pendaftaran Mitra')
          else
            ..._partners.map((partner) {
              final store = partner['store'] is Map
                  ? Map<String, dynamic>.from(partner['store'] as Map)
                  : <String, dynamic>{};
              final pending = partner['partnerStatus'] == 'pending';
              return Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFFFE8DC),
                          child: Icon(
                            Icons.storefront_outlined,
                            color: portalAccent,
                          ),
                        ),
                        title: Text(
                          portalText(store['name']),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${portalText(partner['name'])}  •  ${portalText(partner['email'])}\n'
                          'Status: ${portalText(partner['partnerStatus'])}',
                        ),
                        isThreeLine: true,
                      ),
                      if (store['description'] != null &&
                          store['description'].toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(store['description'].toString()),
                        ),
                      if (pending)
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _decide(partner, 'approved'),
                              icon: const Icon(Icons.check),
                              label: const Text('Setujui'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _decide(partner, 'rejected'),
                              icon: const Icon(Icons.close),
                              label: const Text('Tolak'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      );
}

class _DeveloperProductsPage extends StatefulWidget {
  const _DeveloperProductsPage({required this.api});
  final PortalApi api;

  @override
  State<_DeveloperProductsPage> createState() => _DeveloperProductsPageState();
}

class _DeveloperProductsPageState extends State<_DeveloperProductsPage> {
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
      final result = await widget.api.get('/admin/products');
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

  Future<void> _toggle(Map<String, dynamic> product) async {
    final status = product['status'] == 'paused' ? 'active' : 'paused';
    try {
      await widget.api.patch(
        '/admin/products/${product['id']}/status',
        body: {'status': status},
      );
      await _load();
      if (mounted) {
        portalMessage(
          context,
          status == 'active'
              ? 'Produk kembali tampil di aplikasi User.'
              : 'Produk disembunyikan dari katalog User.',
        );
      }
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
            'Pemantauan produk',
            subtitle: 'Produk Mitra aktif muncul pada katalog aplikasi User.',
          ),
          if (_error != null) _DeveloperError(text: _error!, onRetry: _load),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_products.isEmpty)
            const PortalEmptyState(title: 'Belum ada produk')
          else
            ..._products.map(
              (product) => Card(
                color: Colors.white,
                child: SwitchListTile(
                  value: product['status'] != 'paused',
                  onChanged: (_) => _toggle(product),
                  title: Text(
                    portalText(product['title']),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${portalText(product['ownerName'])}  •  ${portalText(product['category'])}  •  '
                    'Stok ${product['stock'] ?? 0}  •  Rp${portalMoney(product['price'])}',
                  ),
                  secondary: const Icon(Icons.checkroom_outlined),
                ),
              ),
            ),
        ],
      );
}

class _DeveloperOrdersPage extends StatefulWidget {
  const _DeveloperOrdersPage({required this.api});
  final PortalApi api;

  @override
  State<_DeveloperOrdersPage> createState() => _DeveloperOrdersPageState();
}

class _DeveloperOrdersPageState extends State<_DeveloperOrdersPage> {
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
      final result = await widget.api.get('/orders');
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

  Future<void> _setPacked(Map<String, dynamic> order) async {
    try {
      await widget.api.patch(
        '/admin/orders/${order['id']}/status',
        body: {'status': 'Dikemas'},
      );
      await _load();
      if (mounted) portalMessage(context, 'Pesanan ditandai dikemas.');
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

  Future<void> _setShipment(Map<String, dynamic> order) async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const _DeveloperShipmentDialog(),
    );
    if (result == null) return;
    try {
      await widget.api.patch(
        '/admin/orders/${order['id']}/shipment',
        body: {'carrierCode': result.$1, 'resiNumber': result.$2},
      );
      await _load();
      if (mounted) portalMessage(context, 'Resi dan kurir pesanan diperbarui.');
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
            'Transaksi platform',
            subtitle:
                'Pantau status pembayaran dan pengiriman seluruh pesanan.',
          ),
          if (_error != null) _DeveloperError(text: _error!, onRetry: _load),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_orders.isEmpty)
            const PortalEmptyState(title: 'Belum ada transaksi')
          else
            ..._orders.map((order) {
              final items = order['items'] is List
                  ? (order['items'] as List)
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              final status = portalText(order['status']);
              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Text(
                            '${portalText(order['id'])}  •  ${portalDate(order['createdAt'])}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text('Status: $status'),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Pembayaran: ${portalText(order['paymentStatus'])}  •  Total Rp${portalMoney(order['total'])}',
                      ),
                      const Divider(height: 22),
                      ...items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${portalText(item['title'])}  × ${item['quantity'] ?? 1}  •  '
                            'Pemenuhan: ${portalText(item['fulfillmentStatus'], status)}',
                          ),
                        ),
                      ),
                      if (order['resiNumber'] != null &&
                          order['resiNumber'].toString().isNotEmpty)
                        Text(
                          '${portalText(order['carrierName'])}  •  ${order['resiNumber']}',
                        ),
                      if (status == 'Dibayar' || status == 'Dikemas') ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (status == 'Dibayar')
                              OutlinedButton(
                                onPressed: () => _setPacked(order),
                                child: const Text('Tandai dikemas'),
                              ),
                            if (status == 'Dikemas')
                              FilledButton.tonal(
                                onPressed: () => _setShipment(order),
                                child: const Text('Simpan resi & kirim'),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      );
}

class _DeveloperShipmentDialog extends StatefulWidget {
  const _DeveloperShipmentDialog();

  @override
  State<_DeveloperShipmentDialog> createState() =>
      _DeveloperShipmentDialogState();
}

class _DeveloperShipmentDialogState extends State<_DeveloperShipmentDialog> {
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
        title: const Text('Pengiriman pesanan'),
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
                  child: Text(_error!,
                      style: TextStyle(color: Colors.red.shade700)),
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

class _DeveloperSystemPage extends StatefulWidget {
  const _DeveloperSystemPage({required this.api});
  final PortalApi api;

  @override
  State<_DeveloperSystemPage> createState() => _DeveloperSystemPageState();
}

class _DeveloperSystemPageState extends State<_DeveloperSystemPage> {
  final _categoryController = TextEditingController();
  final _platformNameController = TextEditingController();
  final _supportEmailController = TextEditingController();
  List<String> _categories = [];
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _activities = [];
  bool _maintenanceMode = false;
  bool _loading = true;
  bool _savingConfig = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _categoryController.dispose();
    _platformNameController.dispose();
    _supportEmailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.api.get('/admin/categories'),
        widget.api.get('/admin/reports'),
        widget.api.get('/admin/activities'),
        widget.api.get('/admin/config'),
      ]);
      if (!mounted) return;
      setState(() {
        _categories =
            (results[0]['items'] as List).map((value) => '$value').toList();
        _reports = portalRecords(results[1]);
        _activities = portalRecords(results[2]);
        _platformNameController.text =
            portalText(results[3]['platformName'], '');
        _supportEmailController.text =
            portalText(results[3]['supportEmail'], '');
        _maintenanceMode = results[3]['maintenanceMode'] == true;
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

  Future<void> _addCategory() async {
    final name = _categoryController.text.trim();
    if (name.isEmpty) return;
    try {
      await widget.api.post('/admin/categories', body: {'name': name});
      _categoryController.clear();
      await _load();
      if (mounted) portalMessage(context, 'Kategori ditambahkan.');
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

  Future<void> _deleteCategory(String name) async {
    try {
      await widget.api.delete('/admin/categories/${Uri.encodeComponent(name)}');
      await _load();
      if (mounted) portalMessage(context, 'Kategori dihapus.');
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

  Future<void> _resolveReport(
      Map<String, dynamic> report, String status) async {
    try {
      await widget.api.patch(
        '/admin/reports/${report['id']}/status',
        body: {'status': status},
      );
      await _load();
      if (mounted) portalMessage(context, 'Status laporan diperbarui.');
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

  Future<void> _saveConfig() async {
    setState(() => _savingConfig = true);
    try {
      await widget.api.patch(
        '/admin/config',
        body: {
          'platformName': _platformNameController.text.trim(),
          'supportEmail': _supportEmailController.text.trim(),
          'maintenanceMode': _maintenanceMode,
        },
      );
      if (mounted) portalMessage(context, 'Konfigurasi tersimpan.');
    } catch (error) {
      if (mounted) {
        portalMessage(
          context,
          error.toString().replaceFirst('Exception: ', ''),
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _savingConfig = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const PortalSectionTitle(
            'Sistem dan konfigurasi',
            subtitle:
                'Kelola kategori, laporan, aktivitas sistem, dan opsi platform.',
          ),
          if (_error != null) _DeveloperError(text: _error!, onRetry: _load),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else ...[
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kategori produk',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _categoryController,
                            decoration: const InputDecoration(
                              labelText: 'Nama kategori baru',
                            ),
                            onSubmitted: (_) => _addCategory(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _addCategory,
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: _categories
                          .map(
                            (category) => InputChip(
                              label: Text(category),
                              onDeleted: () => _deleteCategory(category),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Laporan dan pengaduan',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                    const SizedBox(height: 10),
                    if (_reports.isEmpty)
                      const Text(
                        'Belum ada laporan masuk. Endpoint laporan User siap menerima pengaduan.',
                        style: TextStyle(color: Colors.black54),
                      )
                    else
                      ..._reports.map(
                        (report) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(portalText(report['subject'])),
                          subtitle: Text(
                            '${portalText(report['userName'])}  •  ${portalDate(report['createdAt'])}\n'
                            '${portalText(report['description'])}',
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            initialValue: report['status']?.toString(),
                            onSelected: (value) =>
                                _resolveReport(report, value),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'open',
                                child: Text('Tandai terbuka'),
                              ),
                              PopupMenuItem(
                                value: 'resolved',
                                child: Text('Tandai selesai'),
                              ),
                            ],
                            child: Chip(
                              label: Text(portalText(report['status'])),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Konfigurasi aplikasi',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _platformNameController,
                      decoration:
                          const InputDecoration(labelText: 'Nama platform'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _supportEmailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration:
                          const InputDecoration(labelText: 'Email dukungan'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _maintenanceMode,
                      title: const Text('Mode pemeliharaan'),
                      subtitle: const Text(
                        'Disimpan sebagai konfigurasi; belum memblokir aplikasi User.',
                      ),
                      onChanged: (value) =>
                          setState(() => _maintenanceMode = value),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _savingConfig ? null : _saveConfig,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(
                          _savingConfig ? 'Menyimpan...' : 'Simpan konfigurasi',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aktivitas sistem',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                    const SizedBox(height: 8),
                    if (_activities.isEmpty)
                      const Text(
                        'Aktivitas akan tercatat setelah operasi manajemen dilakukan.',
                        style: TextStyle(color: Colors.black54),
                      )
                    else
                      ..._activities.take(30).map(
                            (activity) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.bolt_outlined,
                                color: portalAccent,
                              ),
                              title: Text(portalText(activity['action'])),
                              subtitle: Text(
                                '${portalText(activity['actorRole'])}  •  ${portalText(activity['target'])}',
                              ),
                              trailing: Text(portalDate(activity['createdAt'])),
                            ),
                          ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
}

class _DeveloperError extends StatelessWidget {
  const _DeveloperError({required this.text, required this.onRetry});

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
