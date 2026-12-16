import 'package:universal_io/universal_io.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../../data/services/app_data.dart';
import '../../data/services/auth_service.dart';
import '../admin/admin_add_product_page.dart';
import '../auth/login_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  Future<void> _logout(BuildContext context) async {
    AuthService.instance.logout();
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
        final revenue = data.orders.fold<int>(0, (sum, o) => sum + o.price);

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
                      value: '${data.orders.length}',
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
              if (data.orders.isEmpty)
                const Card(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('Belum ada transaksi yang masuk.'),
                  ),
                )
              else
                ...data.orders.map((order) => Card(
                      color: Colors.white,
                      child: ListTile(
                        title: Text(order.title,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            '${order.orderId} • ${order.status}\n${order.paymentMethod} • Rp${_formatMoney(order.price)}'),
                        isThreeLine: true,
                        trailing: order.status == 'Selesai'
                            ? const Icon(Icons.check_circle,
                                color: Colors.green)
                            : IconButton(
                                tooltip: 'Perbarui status',
                                icon: const Icon(Icons.local_shipping_outlined,
                                    color: orange),
                                onPressed: () {
                                  data.advanceTracking(order.orderId);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('Status pesanan diperbarui.')),
                                  );
                                },
                              ),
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
