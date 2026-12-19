import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/services/order_service.dart';
import '../../main.dart';

class TransactionPage extends StatefulWidget {
  const TransactionPage({super.key});

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  final List<OrderRecord> _orders = [];
  Timer? _refreshTimer;
  bool _loading = true;
  bool _showHistory = false;
  String? _error;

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
    if (showLoading && mounted) setState(() => _loading = true);
    try {
      final orders = await OrderService.instance.getOrders();
      if (!mounted) return;
      setState(() {
        _orders
          ..clear()
          ..addAll(orders);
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

  List<OrderRecord> get _visibleOrders => _orders.where((order) {
        final isHistory =
            order.status == 'Selesai' || order.status == 'Dibatalkan';
        return isHistory == _showHistory;
      }).toList();

  int _currentStep(OrderRecord order) {
    switch (order.status) {
      case 'Dibayar':
        return 0;
      case 'Dikemas':
        return 1;
      case 'Dikirim':
        return 2;
      case 'Selesai':
        return 3;
      default:
        return -1;
    }
  }

  String _statusLabel(OrderRecord order) {
    if (order.status == 'Dikirim') return 'Dalam Perjalanan';
    if (order.status == 'Menunggu Pembayaran') return 'Menunggu Pembayaran';
    return order.status;
  }

  String _formatMoney(int value) => value
      .toString()
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');

  String _formatDate(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  String _formatDateTime(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '${_formatDate(value)}, $hour:$minute';
  }

  Future<void> _copyTrackingNumber(String number) async {
    await Clipboard.setData(ClipboardData(text: number));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nomor resi disalin.')),
    );
  }

  Future<void> _openPayment(String orderId) async {
    try {
      final url = await OrderService.instance.getPaymentLink(orderId);
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) throw Exception('Halaman pembayaran tidak dapat dibuka.');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal membuka pembayaran: ${error.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = _visibleOrders;
    return RefreshIndicator(
      color: orange,
      onRefresh: () => _loadOrders(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Transaksi & Pengiriman',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Perbarui status',
                onPressed: () => _loadOrders(),
                icon: const Icon(Icons.refresh, color: orange),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F1EC),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFE9D9CF)),
            ),
            child: Row(
              children: [
                _tabButton('Pesanan Aktif', active: !_showHistory),
                _tabButton('Riwayat', active: _showHistory),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0E7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Gagal memperbarui transaksi: $_error',
                style: const TextStyle(color: Color(0xFF8A3518), fontSize: 12),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_loading && _orders.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (orders.isEmpty)
            _emptyState()
          else
            ...orders.map(_orderCard),
          if (!_loading && orders.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(
                child: Text(
                  'Status diperbarui otomatis dari backend setiap 20 detik.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tabButton(String title, {required bool active}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _showHistory = title == 'Riwayat'),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? orange : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            title,
            style: TextStyle(
              color: active ? Colors.white : ink,
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _orderCard(OrderRecord order) {
    final item = order.items.isEmpty ? null : order.items.first;
    final step = _currentStep(order);
    final isCancelled = order.status == 'Dibatalkan';
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF0E7E0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isCancelled
                        ? const Color(0xFFFFE8E8)
                        : const Color(0xFFF3E4DA),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _statusLabel(order),
                    style: TextStyle(
                      color: isCancelled ? Colors.red.shade700 : orange,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Pesanan #${order.id}',
                  style: const TextStyle(color: Colors.black54, fontSize: 10),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!isCancelled) _progress(order, step),
            if (!isCancelled) const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5F0),
                border: Border.all(color: const Color(0xFFEEDFD4)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _productImage(item?.imageUrl ?? ''),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item?.title ?? 'Pesanan FitMatch',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        Text(
                          'Jumlah ${item?.quantity ?? 0}'
                          '${order.items.length > 1 ? ' • +${order.items.length - 1} produk' : ''}',
                          style: const TextStyle(
                              color: Colors.black54, fontSize: 10),
                        ),
                        Text(
                          'Rp ${_formatMoney(order.total)}',
                          style: const TextStyle(
                            color: orange,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 13),
            _detailRow(
              Icons.schedule,
              'Estimasi tiba',
              order.status == 'Dikirim'
                  ? 'Mengikuti pembaruan ekspedisi'
                  : order.status == 'Selesai'
                      ? 'Pesanan telah tiba'
                      : 'Diperbarui setelah dikirim',
            ),
            if (order.carrierName?.isNotEmpty == true)
              _detailRow(
                Icons.local_shipping_outlined,
                'Kurir',
                order.carrierName!,
              ),
            if (order.resiNumber.isNotEmpty)
              _trackingNumberRow(order.resiNumber),
            if (order.status == 'Menunggu Pembayaran')
              _detailRow(
                Icons.payment,
                'Pembayaran',
                order.paymentStatus,
              ),
            if (order.status == 'Menunggu Pembayaran')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _openPayment(order.id),
                  style: TextButton.styleFrom(foregroundColor: orange),
                  icon: const Icon(Icons.payment, size: 15),
                  label: const Text('Bayar sekarang'),
                ),
              ),
            if (order.trackingSyncError?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Text(
                  'Pembaruan resi tertunda: ${order.trackingSyncError}',
                  style: const TextStyle(
                    color: Color(0xFF9A4A16),
                    fontSize: 10,
                  ),
                ),
              ),
            if (order.trackingHistory.isNotEmpty)
              Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                  visualDensity: VisualDensity.compact,
                ),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 6),
                  title: Text(
                    'Laporan pengiriman (${order.trackingHistory.length})',
                    style: const TextStyle(
                      color: ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  children: order.trackingHistory.reversed
                      .map(_trackingEvent)
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _progress(OrderRecord order, int currentStep) {
    const labels = ['Pembayaran', 'Dikemas', 'Dikirim', 'Tiba'];
    const icons = [
      Icons.payments_outlined,
      Icons.inventory_2_outlined,
      Icons.local_shipping_outlined,
      Icons.location_on_outlined,
    ];
    return Row(
      children: List.generate(labels.length, (index) {
        final completed = currentStep >= index;
        final active = currentStep == index;
        final color = completed ? orange : const Color(0xFFEFEAE4);
        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 31,
                      height: 31,
                      decoration: BoxDecoration(
                        color: active ? orange : color,
                        shape: BoxShape.circle,
                        border: active
                            ? Border.all(
                                color: const Color(0xFFFFD6C1), width: 3)
                            : null,
                      ),
                      child: Icon(
                        icons[index],
                        size: 15,
                        color: completed ? Colors.white : Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      labels[index],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9,
                        color: completed ? ink : Colors.black54,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (index < labels.length - 1)
                Container(
                  height: 2,
                  width: 15,
                  margin: const EdgeInsets.only(bottom: 16),
                  color: currentStep > index ? orange : color,
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _productImage(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 60,
        height: 60,
        child: url.isEmpty
            ? Container(
                color: const Color(0xFFEDE5DF),
                child: const Icon(Icons.checkroom, color: orange),
              )
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFFEDE5DF),
                  child: const Icon(Icons.checkroom, color: orange),
                ),
              ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: orange),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 11, color: ink)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10,
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _trackingNumberRow(String number) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.confirmation_number_outlined,
              size: 14, color: orange),
          const SizedBox(width: 8),
          const Text('Nomor Resi', style: TextStyle(fontSize: 11, color: ink)),
          const Spacer(),
          Flexible(
            child: Text(
              number,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 10, color: ink, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () => _copyTrackingNumber(number),
            style: TextButton.styleFrom(
              foregroundColor: orange,
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 7),
            ),
            child: const Text('Salin', style: TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }

  Widget _trackingEvent(OrderTrackingRecord event) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.circle, size: 8, color: orange),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.status,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      _formatDateTime(event.timestamp),
                      style:
                          const TextStyle(color: Colors.black54, fontSize: 9),
                    ),
                  ],
                ),
                if (event.description.isNotEmpty)
                  Text(
                    event.description,
                    style: const TextStyle(color: ink, fontSize: 10),
                  ),
                if (event.location?.isNotEmpty == true)
                  Text(
                    event.location!,
                    style: const TextStyle(color: Colors.black54, fontSize: 9),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0E7E0)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0xFFF5E9E0),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.checkroom, color: orange, size: 27),
          ),
          const SizedBox(height: 13),
          Text(
            _showHistory ? 'Belum ada riwayat pesanan' : 'Belum ada pesanan',
            style: const TextStyle(
                color: ink, fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          const Text(
            'Temukan inspirasi outfit yang pas dengan gaya dan kebutuhanmu.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 11),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ExplorePage()),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: orange,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.explore_outlined, size: 16),
            label: const Text('Jelajahi Outfit'),
          ),
        ],
      ),
    );
  }
}
