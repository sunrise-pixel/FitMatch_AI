import 'package:flutter/material.dart';
import '../../main.dart';
import '../../data/services/app_data.dart';

class TransactionPage extends StatelessWidget {
  const TransactionPage({super.key});

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData.I;
    return AnimatedBuilder(
      animation: data,
      builder: (_, __) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('Transaksi & Tracking',
              style: TextStyle(
                  fontSize: 25, fontWeight: FontWeight.w900, color: ink)),
          const Text(
              'Status pesanan diperbarui otomatis (mode simulasi). Integrasi lokasi kurir nyata memerlukan API ekspedisi.',
              style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: sage, borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                const Icon(Icons.local_shipping_outlined, size: 34, color: ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Total ${data.orders.length} transaksi tercatat',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (data.orders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(
                  child: Text(
                      'Belum ada pesanan. Coba pesan outfit dari menu Beranda!')),
            ),
          ...data.orders.map(
            (o) => Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(o.orderId,
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, color: ink)),
                        Chip(
                          label: Text(o.status,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold)),
                          backgroundColor: o.status == 'Selesai' ? sage : peach,
                        ),
                      ],
                    ),
                    Text('${o.title} (${o.quantity}x)',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text('Total: Rp${o.price} • ${o.paymentStatus}',
                        style: const TextStyle(
                            color: orange,
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                    Text('No. Resi: ${o.resiNumber}',
                        style: const TextStyle(
                            color: Colors.black54, fontSize: 12)),
                    const Divider(height: 22),
                    const Text('Riwayat Tracking Otomatis:',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    ...o.trackingHistory.map(
                      (log) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_circle,
                                size: 16, color: orange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(log.status,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13)),
                                      Text(_formatTime(log.timestamp),
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.black45)),
                                    ],
                                  ),
                                  Text(log.description,
                                      style: const TextStyle(
                                          fontSize: 12, color: Colors.black87)),
                                  if (log.location != null)
                                    Text('Lokasi: ${log.location}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.black54)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
