import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class OrderLineRecord {
  final String itemId;
  final String title;
  final int quantity;
  final int unitPrice;
  final String imageUrl;

  const OrderLineRecord({
    required this.itemId,
    required this.title,
    required this.quantity,
    required this.unitPrice,
    required this.imageUrl,
  });

  factory OrderLineRecord.fromJson(Map<String, dynamic> json) {
    return OrderLineRecord(
      itemId: json['itemId']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Produk',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['price'] as num?)?.toInt() ?? 0,
      imageUrl: json['imageUrl']?.toString() ?? '',
    );
  }
}

class OrderTrackingRecord {
  final String status;
  final String description;
  final DateTime timestamp;
  final String? location;

  const OrderTrackingRecord({
    required this.status,
    required this.description,
    required this.timestamp,
    this.location,
  });

  factory OrderTrackingRecord.fromJson(Map<String, dynamic> json) {
    return OrderTrackingRecord(
      status: json['status']?.toString() ?? 'Pembaruan',
      description: json['description']?.toString() ?? '',
      timestamp:
          DateTime.tryParse(json['timestamp']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      location: json['location']?.toString(),
    );
  }
}

class OrderRecord {
  final String id;
  final int total;
  final String paymentMethod;
  final String paymentStatus;
  final String status;
  final String resiNumber;
  final String? carrierCode;
  final String? carrierName;
  final String? paymentRedirectUrl;
  final String? trackingSyncError;
  final DateTime createdAt;
  final List<OrderLineRecord> items;
  final List<OrderTrackingRecord> trackingHistory;

  const OrderRecord({
    required this.id,
    required this.total,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.status,
    required this.resiNumber,
    required this.createdAt,
    required this.items,
    required this.trackingHistory,
    this.carrierCode,
    this.carrierName,
    this.paymentRedirectUrl,
    this.trackingSyncError,
  });

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawHistory = json['trackingHistory'];
    return OrderRecord(
      id: json['id']?.toString() ?? '',
      total: (json['total'] as num?)?.toInt() ?? 0,
      paymentMethod: json['paymentMethod']?.toString() ?? 'Midtrans',
      paymentStatus: json['paymentStatus']?.toString() ?? 'Menunggu Pembayaran',
      status: json['status']?.toString() ?? 'Menunggu Pembayaran',
      resiNumber: json['resiNumber']?.toString() ?? '',
      carrierCode: json['carrierCode']?.toString(),
      carrierName: json['carrierName']?.toString(),
      paymentRedirectUrl: json['paymentRedirectUrl']?.toString(),
      trackingSyncError: json['trackingSyncError']?.toString(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) =>
                  OrderLineRecord.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
      trackingHistory: rawHistory is List
          ? rawHistory
              .whereType<Map>()
              .map((event) => OrderTrackingRecord.fromJson(
                  Map<String, dynamic>.from(event)))
              .toList()
          : const [],
    );
  }
}

class OrderService {
  OrderService._();

  static final OrderService instance = OrderService._();

  Future<OrderRecord> checkout(Map<String, int> cart) async {
    if (cart.isEmpty) throw Exception('Keranjang masih kosong.');
    final response = await _request(
      'POST',
      '/orders',
      body: {
        'items': cart.entries
            .map((entry) => {
                  'itemId': entry.key,
                  'quantity': entry.value,
                })
            .toList(),
      },
    );
    return OrderRecord.fromJson(response);
  }

  Future<List<OrderRecord>> getOrders() async {
    final response = await _request('GET', '/orders');
    final items = response['items'];
    if (items is! List) {
      throw Exception('Format daftar pesanan dari backend tidak valid.');
    }
    return items
        .whereType<Map>()
        .map((item) => OrderRecord.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<String> getPaymentLink(String orderId) async {
    final response = await _request('POST', '/orders/$orderId/payment-link');
    final url = response['paymentRedirectUrl']?.toString();
    if (url == null || url.isEmpty) {
      throw Exception('Tautan pembayaran Midtrans tidak tersedia.');
    }
    return url;
  }

  Future<OrderRecord> updateStatus(String orderId, String status) async {
    final response = await _request(
      'PATCH',
      '/admin/orders/$orderId/status',
      body: {'status': status},
    );
    return OrderRecord.fromJson(response);
  }

  Future<OrderRecord> setShipment({
    required String orderId,
    required String carrierCode,
    required String resiNumber,
  }) async {
    final response = await _request(
      'PATCH',
      '/admin/orders/$orderId/shipment',
      body: {
        'carrierCode': carrierCode,
        'resiNumber': resiNumber,
      },
    );
    return OrderRecord.fromJson(response);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final token = AuthService.instance.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir. Silakan login kembali.');
    }

    final uri = Uri.parse('$apiBaseUrl$path');
    final headers = {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };
    final requestBody = body == null ? null : jsonEncode(body);
    final response = switch (method) {
      'POST' => await http.post(uri, headers: headers, body: requestBody),
      'PATCH' => await http.patch(uri, headers: headers, body: requestBody),
      'GET' => await http.get(uri, headers: headers),
      _ => throw ArgumentError.value(
          method, 'method', 'Metode HTTP tidak didukung.'),
    };
    final Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Respons bukan objek JSON.');
      }
      data = decoded;
    } on FormatException {
      throw Exception('Backend mengirim respons yang tidak dapat dibaca.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data['message'];
      throw Exception(
        message is List
            ? message.join(', ')
            : message?.toString() ?? 'Permintaan pesanan gagal.',
      );
    }
    return data;
  }
}
