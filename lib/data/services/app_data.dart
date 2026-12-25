import 'package:flutter/foundation.dart';
import 'dart:typed_data';

class Clothing {
  final String name;
  final String category;
  final String color;
  final String? imagePath;
  final Uint8List? imageBytes;
  final bool isLocalFile;

  Clothing(
    this.name,
    this.category,
    this.color, {
    this.imagePath,
    this.imageBytes,
    this.isLocalFile = false,
  });
}

class ProductItem {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String occasion;
  final int price;
  int stock;
  final String tag;
  final String primaryImage;
  final String secondaryImage;
  final bool isLocalFile;

  ProductItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    this.occasion = 'Kuliah',
    required this.price,
    required this.stock,
    required this.tag,
    required this.primaryImage,
    required this.secondaryImage,
    this.isLocalFile = false,
  });
}

class TrackingLog {
  final String status;
  final String description;
  final DateTime timestamp;
  final String? location;

  TrackingLog({
    required this.status,
    required this.description,
    required this.timestamp,
    this.location,
  });
}

class ShippingAddress {
  final String id;
  final String recipientName;
  final String phone;
  final String region;
  final String fullAddress;
  final String postalCode;
  final String label;
  final bool isDefault;

  const ShippingAddress({
    required this.id,
    required this.recipientName,
    required this.phone,
    required this.region,
    required this.fullAddress,
    required this.postalCode,
    required this.label,
    required this.isDefault,
  });

  ShippingAddress copyWith({bool? isDefault}) => ShippingAddress(
        id: id,
        recipientName: recipientName,
        phone: phone,
        region: region,
        fullAddress: fullAddress,
        postalCode: postalCode,
        label: label,
        isDefault: isDefault ?? this.isDefault,
      );
}

class OrderItem {
  final String orderId;
  final String itemId;
  final String title;
  final int quantity;
  final int price;
  final String paymentMethod;
  final String paymentStatus;
  final String resiNumber;
  String status;
  final List<TrackingLog> trackingHistory;

  OrderItem({
    required this.orderId,
    required this.itemId,
    required this.title,
    required this.quantity,
    required this.price,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.resiNumber,
    required this.status,
    required this.trackingHistory,
  });
}

class AppData extends ChangeNotifier {
  static final AppData I = AppData._();

  String name = 'Maula Adiba Mufadol';
  String style = 'Casual & Minimalist';
  String language = 'Bahasa Indonesia';
  Uint8List? profileImageBytes;
  bool notifications = true;
  final List<ShippingAddress> shippingAddresses = [];

  final List<Clothing> clothes = [
    Clothing('Kemeja linen sage', 'Atasan', 'Sage'),
    Clothing('Outer denim', 'Outerwear', 'Biru denim'),
    Clothing('Celana straight cut', 'Bawahan', 'Cream'),
    Clothing('Sneakers putih', 'Sepatu', 'Putih'),
  ];

  final List<ProductItem> products = [
    ProductItem(
      id: 'PRD-001',
      title: 'Casual Earth Tone Set',
      subtitle: 'Nyaman untuk kuliah dan jalan santai',
      category: 'Casual',
      occasion: 'Kuliah',
      price: 285000,
      stock: 10,
      tag: 'Pilihan AI',
      primaryImage:
          'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=800&auto=format&fit=crop',
      secondaryImage:
          'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=800&auto=format&fit=crop',
    ),
    ProductItem(
      id: 'PRD-002',
      title: 'Clean & Minimalist',
      subtitle: 'Simpel, rapi, dan mudah dipadukan untuk kerja',
      category: 'Minimalist',
      occasion: 'Kerja',
      price: 320000,
      stock: 7,
      tag: 'Trending',
      primaryImage:
          'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=800&auto=format&fit=crop',
      secondaryImage:
          'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?w=800&auto=format&fit=crop',
    ),
    ProductItem(
      id: 'PRD-003',
      title: 'Urban Streetwear Hoodie Set',
      subtitle: 'Tampil santai dan keren saat nongkrong',
      category: 'Streetwear',
      occasion: 'Nongkrong',
      price: 310000,
      stock: 8,
      tag: 'Favorit',
      primaryImage:
          'https://images.unsplash.com/photo-1523398002811-999ca8dec234?w=800&auto=format&fit=crop',
      secondaryImage:
          'https://images.unsplash.com/photo-1512436991641-6745cdb1723f?w=800&auto=format&fit=crop',
    ),
    ProductItem(
      id: 'PRD-004',
      title: 'Classic Formal Blazer Look',
      subtitle: 'Elegan dan profesional untuk acara formal',
      category: 'Formal',
      occasion: 'Formal',
      price: 450000,
      stock: 5,
      tag: 'Formal',
      primaryImage:
          'https://images.unsplash.com/photo-1507679799987-c73779587ccf?w=800&auto=format&fit=crop',
      secondaryImage:
          'https://images.unsplash.com/photo-1594938298603-c8148c4dae35?w=800&auto=format&fit=crop',
    ),
  ];

  final List<OrderItem> orders = [];
  final Map<String, int> cart = {};
  final Set<String> _remoteCatalogIds = {};
  final Set<String> _locallyModifiedCatalogIds = {};
  final Set<String> _locallyDeletedCatalogIds = {};

  AppData._() {
    _remoteCatalogIds.addAll(products.map((product) => product.id));
  }

  void mergeRemoteCatalog(List<ProductItem> remoteProducts) {
    final incomingIds = remoteProducts.map((product) => product.id).toSet();
    products.removeWhere(
      (product) =>
          _remoteCatalogIds.contains(product.id) &&
          !incomingIds.contains(product.id) &&
          !_locallyModifiedCatalogIds.contains(product.id) &&
          !_locallyDeletedCatalogIds.contains(product.id),
    );
    for (final remote in remoteProducts) {
      if (_locallyModifiedCatalogIds.contains(remote.id) ||
          _locallyDeletedCatalogIds.contains(remote.id)) {
        continue;
      }
      final index = products.indexWhere((product) => product.id == remote.id);
      if (index == -1) {
        products.insert(0, remote);
      } else {
        products[index] = remote;
      }
    }
    _remoteCatalogIds
      ..clear()
      ..addAll(incomingIds);
    notifyListeners();
  }

  void addToCart(String productId, {int quantity = 1}) {
    if (quantity <= 0) return;
    final matches = products.where((p) => p.id == productId);
    if (matches.isEmpty) return;
    final product = matches.first;
    final next = (cart[productId] ?? 0) + quantity;
    if (next <= product.stock) cart[productId] = next;
    notifyListeners();
  }

  void setCartQuantity(String productId, int quantity) {
    final matches = products.where((p) => p.id == productId);
    if (matches.isEmpty) return;
    final product = matches.first;
    if (quantity <= 0) {
      cart.remove(productId);
    } else if (quantity <= product.stock) {
      cart[productId] = quantity;
    }
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  int get cartTotal => cart.entries.fold(0, (sum, e) {
        final product = products.firstWhere((p) => p.id == e.key);
        return sum + product.price * e.value;
      });

  // CRUD Lemari User
  void add(Clothing item) {
    clothes.insert(0, item);
    notifyListeners();
  }

  void updateClothing(int index, Clothing updated) {
    if (index >= 0 && index < clothes.length) {
      clothes[index] = updated;
      notifyListeners();
    }
  }

  void remove(int index) {
    if (index >= 0 && index < clothes.length) {
      clothes.removeAt(index);
      notifyListeners();
    }
  }

  void saveProfile(String newName, String newStyle) {
    if (newName.trim().isNotEmpty) name = newName.trim();
    style = newStyle;
    notifyListeners();
  }

  void setNotifications(bool v) {
    notifications = v;
    notifyListeners();
  }

  void setLanguage(String newLanguage) {
    language = newLanguage;
    notifyListeners();
  }

  void setProfileImage(Uint8List? imageBytes) {
    profileImageBytes = imageBytes;
    notifyListeners();
  }

  void saveShippingAddress(ShippingAddress address) {
    final existingIndex =
        shippingAddresses.indexWhere((saved) => saved.id == address.id);
    if (existingIndex == -1) {
      shippingAddresses.add(address);
    } else {
      shippingAddresses[existingIndex] = address;
    }

    if (address.isDefault ||
        !shippingAddresses.any((saved) => saved.isDefault)) {
      for (var index = 0; index < shippingAddresses.length; index++) {
        shippingAddresses[index] = shippingAddresses[index].copyWith(
          isDefault: shippingAddresses[index].id == address.id,
        );
      }
    }
    notifyListeners();
  }

  void setDefaultShippingAddress(String addressId) {
    for (var index = 0; index < shippingAddresses.length; index++) {
      shippingAddresses[index] = shippingAddresses[index].copyWith(
        isDefault: shippingAddresses[index].id == addressId,
      );
    }
    notifyListeners();
  }

  void removeShippingAddress(String addressId) {
    final removedDefault = shippingAddresses
        .any((address) => address.id == addressId && address.isDefault);
    shippingAddresses.removeWhere((address) => address.id == addressId);
    if (removedDefault && shippingAddresses.isNotEmpty) {
      shippingAddresses[0] = shippingAddresses[0].copyWith(isDefault: true);
    }
    notifyListeners();
  }

  // Admin CRUD: CREATE
  void addProductByAdmin({
    required String title,
    required String subtitle,
    required String category,
    String occasion = 'Kuliah',
    required int price,
    required int stock,
    required String primaryImagePath,
    required String secondaryImagePath,
    bool isLocalFile = true,
  }) {
    products.insert(
      0,
      ProductItem(
        id: 'PRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
        title: title,
        subtitle: subtitle,
        category: category,
        occasion: occasion,
        price: price,
        stock: stock,
        tag: 'Baru (Admin)',
        primaryImage: primaryImagePath,
        secondaryImage: secondaryImagePath,
        isLocalFile: isLocalFile,
      ),
    );
    notifyListeners();
  }

  // Admin CRUD: UPDATE
  void updateProductByAdmin({
    required String id,
    required String title,
    required String subtitle,
    required String category,
    required String occasion,
    required int price,
    required int stock,
    String? primaryImagePath,
    String? secondaryImagePath,
    bool? isLocalFile,
  }) {
    final idx = products.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _locallyModifiedCatalogIds.add(id);
    final old = products[idx];
    products[idx] = ProductItem(
      id: old.id,
      title: title,
      subtitle: subtitle,
      category: category,
      occasion: occasion,
      price: price,
      stock: stock,
      tag: old.tag,
      primaryImage: primaryImagePath ?? old.primaryImage,
      secondaryImage: secondaryImagePath ?? old.secondaryImage,
      isLocalFile: isLocalFile ?? old.isLocalFile,
    );
    notifyListeners();
  }

  // Admin CRUD: DELETE
  void deleteProductByAdmin(String id) {
    if (_remoteCatalogIds.contains(id)) {
      _locallyDeletedCatalogIds.add(id);
    }
    products.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  // Transaksi Database Atomik
  String buyProductAtomic({
    required ProductItem product,
    required int qty,
    required String paymentMethod,
  }) {
    if (qty <= 0) return 'Jumlah pesanan tidak valid.';
    if (product.stock < qty) return 'Gagal: Stok barang tidak mencukupi!';

    final int backupStock = product.stock;
    final String orderId =
        'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final String resi =
        'FMX${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}ID';

    try {
      final newOrder = OrderItem(
        orderId: orderId,
        itemId: product.id,
        title: product.title,
        quantity: qty,
        price: product.price * qty,
        paymentMethod: paymentMethod,
        paymentStatus: 'LUNAS ($paymentMethod)',
        resiNumber: resi,
        status: 'Pesanan Dibuat',
        trackingHistory: [
          TrackingLog(
            status: 'Pesanan Dibuat',
            description:
                'Pembayaran via $paymentMethod terverifikasi & pesanan diteruskan ke gudang.',
            timestamp: DateTime.now(),
          ),
        ],
      );

      product.stock -= qty;
      if (product.stock < 0) {
        throw Exception('Stok minus terdeteksi, melakukan rollback.');
      }

      orders.insert(0, newOrder);
      notifyListeners();
      return 'SUCCESS';
    } catch (e) {
      product.stock = backupStock;
      notifyListeners();
      return 'Transaksi dibatalkan (Rollback): $e';
    }
  }

  String buyCartAtomic({required String paymentMethod}) {
    if (cart.isEmpty) return 'Keranjang masih kosong.';
    for (final entry in cart.entries) {
      final product = products.firstWhere((p) => p.id == entry.key);
      if (entry.value <= 0 || product.stock < entry.value) {
        return 'Stok ${product.title} tidak mencukupi.';
      }
    }
    final orderId =
        'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final resi =
        'FMX${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}ID';
    final backups = <ProductItem, int>{};
    try {
      for (final entry in cart.entries) {
        final product = products.firstWhere((p) => p.id == entry.key);
        backups[product] = product.stock;
        product.stock -= entry.value;
        orders.insert(
            0,
            OrderItem(
              orderId: orderId,
              itemId: product.id,
              title: product.title,
              quantity: entry.value,
              price: product.price * entry.value,
              paymentMethod: paymentMethod,
              paymentStatus: 'LUNAS ($paymentMethod)',
              resiNumber: resi,
              status: 'Pesanan Dibuat',
              trackingHistory: [
                TrackingLog(
                  status: 'Pesanan Dibuat',
                  description:
                      'Pembayaran gabungan terverifikasi. Pesanan diteruskan ke gudang.',
                  timestamp: DateTime.now(),
                  location: 'Gudang FitMatch',
                )
              ],
            ));
      }
      cart.clear();
      notifyListeners();
      return 'SUCCESS';
    } catch (e) {
      backups.forEach((product, stock) => product.stock = stock);
      orders.removeWhere((o) => o.orderId == orderId);
      notifyListeners();
      return 'Transaksi dibatalkan: $e';
    }
  }

  void advanceTracking(String orderId) {
    final idx = orders.indexWhere((o) => o.orderId == orderId);
    if (idx == -1) return;

    final order = orders[idx];
    const stages = [
      (
        'Pesanan Dibuat',
        'Pembayaran terverifikasi & pesanan diteruskan ke gudang.'
      ),
      ('Dikemas', 'Admin/penjual sedang mengemas paket dan mencetak resi.'),
      (
        'Dikirim',
        'Paket telah diserahkan ke kurir ekspedisi menuju alamat tujuan.'
      ),
      ('Selesai', 'Paket telah diterima oleh pembeli. Transaksi selesai.'),
    ];

    final currentStageIdx = stages.indexWhere((s) => s.$1 == order.status);
    if (currentStageIdx != -1 && currentStageIdx < stages.length - 1) {
      final next = stages[currentStageIdx + 1];
      order.status = next.$1;
      order.trackingHistory.insert(
        0,
        TrackingLog(
          status: next.$1,
          description: next.$2,
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    }
  }
}
