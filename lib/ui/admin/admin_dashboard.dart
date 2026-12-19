import 'dart:async';

import 'package:universal_io/universal_io.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../../data/services/app_data.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/order_service.dart';
import '../admin/admin_add_product_page.dart';
import '../auth/login_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final List<OrderRecord> _orders = [];
  Timer? _refreshTimer;
  bool _ordersLoading = true;
  String? _ordersError;

  @override
  void initState() {
    super.initState();
    _loadOrders();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _loadOrders(showLoading: false),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadOrders({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _ordersLoading = true);
    try {
      final orders = await OrderService.instance.getOrders();
      if (!mounted) return;
      setState(() {
        _orders
          ..clear()
          ..addAll(orders);
        _ordersError = null;
        _ordersLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _ordersError = error.toString().replaceFirst('Exception: ', '');
        _ordersLoading = false;
      });
    }
  }

  Future<void> _setOrderStatus(OrderRecord order, String status) async {
    try {
      await OrderService.instance.updateStatus(order.id, status);
      await _loadOrders(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Pesanan ${order.id} diperbarui menjadi $status.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal memperbarui pesanan: ${error.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  Future<void> _showShipmentDialog(OrderRecord order) async {
    final resiController = TextEditingController();
    String carrierCode = 'jnt';
    bool saving = false;
    String? errorText;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Serahkan ke ekspedisi'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: carrierCode,
                  decoration: const InputDecoration(labelText: 'Kurir'),
                  items: const [
                    DropdownMenuItem(value: 'jnt', child: Text('J&T Express')),
                    DropdownMenuItem(value: 'jne', child: Text('JNE')),
                    DropdownMenuItem(value: 'sicepat', child: Text('SiCepat')),
                    DropdownMenuItem(
                        value: 'anteraja', child: Text('AnterAja')),
                    DropdownMenuItem(
                        value: 'pos', child: Text('Pos Indonesia')),
                    DropdownMenuItem(value: 'tiki', child: Text('TIKI')),
                    DropdownMenuItem(
                        value: 'ninja', child: Text('Ninja Xpress')),
                  ],
                  onChanged: saving
                      ? null
                      : (value) => setDialogState(
                            () => carrierCode = value ?? 'jnt',
                          ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: resiController,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Nomor resi / AWB',
                    hintText: 'Masukkan nomor dari ekspedisi',
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorText!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: orange),
              onPressed: saving
                  ? null
                  : () async {
                      if (resiController.text.trim().length < 5) {
                        setDialogState(
                          () => errorText = 'Masukkan nomor resi yang valid.',
                        );
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        errorText = null;
                      });
                      try {
                        await OrderService.instance.setShipment(
                          orderId: order.id,
                          carrierCode: carrierCode,
                          resiNumber: resiController.text.trim(),
                        );
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        await _loadOrders(showLoading: false);
                      } catch (error) {
                        setDialogState(() {
                          saving = false;
                          errorText =
                              error.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan & kirim'),
            ),
          ],
        ),
      ),
    );
    resiController.dispose();
  }

  Future<void> _logout(BuildContext context) async {
    await AuthService.instance.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _confirmDelete(BuildContext context, ProductItem product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: Text('Yakin ingin menghapus "${product.title}" dari katalog?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              AppData.I.deleteProductByAdmin(product.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Produk "${product.title}" dihapus.')),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppData.I,
      builder: (context, _) {
        final data = AppData.I;
        final totalStock =
            data.products.fold<int>(0, (sum, p) => sum + p.stock);
        final revenue = _orders
            .where((order) => order.paymentStatus == 'Dibayar')
            .fold<int>(0, (sum, order) => sum + order.total);

        return Scaffold(
          appBar: AppBar(
            title: const Text('FitMatch AI • Admin'),
            actions: [
              IconButton(
                tooltip: 'Keluar',
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF34302D), Color(0xFF76503F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.admin_panel_settings,
                        color: Colors.white, size: 34),
                    SizedBox(height: 12),
                    Text('Dashboard Admin',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w900)),
                    SizedBox(height: 4),
                    Text(
                        'Kelola CRUD katalog produk dan pantau transaksi FitMatch AI.',
                        style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _StatCard(
                      title: 'Produk',
                      value: '${data.products.length}',
                      icon: Icons.checkroom),
                  _StatCard(
                      title: 'Total Stok',
                      value: '$totalStock',
                      icon: Icons.inventory_2_outlined),
                  _StatCard(
                      title: 'Transaksi',
                      value: '${_orders.length}',
                      icon: Icons.receipt_long),
                  _StatCard(
                      title: 'Nilai Transaksi',
                      value: 'Rp${_formatMoney(revenue)}',
                      icon: Icons.payments_outlined),
                ],
              ),
              const SizedBox(height: 22),
              const Text('Manajemen Katalog (CRUD)',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: orange,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AdminAddProductPage()),
                ),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Tambah Produk Baru'),
              ),
              const SizedBox(height: 12),
              if (data.products.isEmpty)
                const Card(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                        'Belum ada produk di katalog. Klik "Tambah Produk Baru".'),
                  ),
                )
              else
                ...data.products.map((product) => Card(
                      color: Colors.white,
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 46,
                            height: 46,
                            child: product.isLocalFile
                                ? Image.file(File(product.primaryImage),
                                    fit: BoxFit.cover)
                                : Image.network(
                                    product.primaryImage,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const CircleAvatar(
                                      backgroundColor: peach,
                                      child:
                                          Icon(Icons.checkroom, color: orange),
                                    ),
                                  ),
                          ),
                        ),
                        title: Text(product.title,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${product.category} • ${product.occasion} • Stok ${product.stock}\nRp${_formatMoney(product.price)}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit produk',
                              icon: const Icon(Icons.edit_outlined, color: ink),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AdminAddProductPage(
                                      existingProduct: product),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus produk',
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                              onPressed: () => _confirmDelete(context, product),
                            ),
                          ],
                        ),
                      ),
                    )),
              const SizedBox(height: 22),
              const Text('Transaksi Terbaru',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 10),
              if (_ordersLoading && _orders.isEmpty)
                const Card(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_ordersError != null)
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text('Gagal memuat pesanan: $_ordersError'),
                  ),
                )
              else if (_orders.isEmpty)
                const Card(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('Belum ada transaksi yang masuk.'),
                  ),
                )
              else
                ..._orders.map((order) => Card(
                      color: Colors.white,
                      child: ListTile(
                        title: Text(
                          order.items.isEmpty
                              ? order.id
                              : order.items
                                  .map((item) => item.title)
                                  .join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${order.id} • ${order.status}\n'
                          '${order.paymentStatus} • Rp${_formatMoney(order.total)}'
                          '${order.resiNumber.isEmpty ? '' : '\n${order.carrierName ?? ''} • ${order.resiNumber}'}',
                        ),
                        isThreeLine: true,
                        trailing: _orderAction(order),
                      ),
                    )),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Keluar dari akun Admin'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget? _orderAction(OrderRecord order) {
    if (order.status == 'Dibayar') {
      return IconButton(
        tooltip: 'Tandai dikemas',
        icon: const Icon(Icons.inventory_2_outlined, color: orange),
        onPressed: () => _setOrderStatus(order, 'Dikemas'),
      );
    }
    if (order.status == 'Dikemas') {
      return IconButton(
        tooltip: 'Masukkan resi dan kirim',
        icon: const Icon(Icons.local_shipping_outlined, color: orange),
        onPressed: () => _showShipmentDialog(order),
      );
    }
    if (order.status == 'Selesai') {
      return const Icon(Icons.check_circle, color: Colors.green);
    }
    if (order.status == 'Dikirim') {
      return IconButton(
        tooltip: 'Perbarui status tracking',
        icon: const Icon(Icons.refresh, color: orange),
        onPressed: () => _loadOrders(),
      );
    }
    return null;
  }

  static String _formatMoney(int value) => value
      .toString()
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard(
      {required this.title, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: orange),
            Text(value,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w900, color: ink)),
            Text(title,
                style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ],
        ),
      );
}
