import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_data.dart';

const String _catalogApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:3000/api',
);

class CatalogService {
  CatalogService._();

  static final CatalogService instance = CatalogService._();

  Future<void> refreshProducts() async {
    final response = await http
        .get(Uri.parse('$_catalogApiBaseUrl/products'))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
          'Katalog backend gagal dimuat (HTTP ${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
      throw const FormatException('Format katalog backend tidak valid.');
    }
    final baseUri = Uri.parse(_catalogApiBaseUrl);
    final items = (decoded['items'] as List)
        .whereType<Map>()
        .map((raw) {
          final item = Map<String, dynamic>.from(raw);
          final primaryImage = _resolveImage(baseUri, item['primaryImage']);
          final secondaryImage = _resolveImage(
            baseUri,
            item['secondaryImage'],
            fallback: primaryImage,
          );
          return ProductItem(
            id: item['id']?.toString() ?? '',
            title: item['title']?.toString() ?? 'Produk',
            subtitle: item['subtitle']?.toString() ?? '',
            category: item['category']?.toString() ?? 'Casual',
            occasion: item['occasion']?.toString() ?? 'Kuliah',
            price: (item['price'] as num?)?.toInt() ?? 0,
            stock: (item['stock'] as num?)?.toInt() ?? 0,
            tag: item['tag']?.toString() ?? '',
            primaryImage: primaryImage,
            secondaryImage: secondaryImage,
          );
        })
        .where((product) => product.id.isNotEmpty)
        .toList();
    AppData.I.mergeRemoteCatalog(items);
  }

  String _resolveImage(Uri baseUri, Object? value, {String fallback = ''}) {
    final image = value?.toString() ?? '';
    if (image.isEmpty) return fallback;
    final uri = Uri.tryParse(image);
    if (uri == null || uri.hasScheme) return image;
    return baseUri.resolve(image).toString();
  }
}
