import 'package:flutter_test/flutter_test.dart';
import 'package:fitmatch_ai_flutter/data/services/app_data.dart';

void main() {
  test('remote catalog updates matching items and preserves local-only items',
      () {
    final appData = AppData.I;
    final originalProducts = List<ProductItem>.from(appData.products);
    const localOnlyId = 'LOCAL-CATALOG-TEST';
    const partnerProductId = 'PARTNER-CATALOG-TEST';
    appData.products.add(
      ProductItem(
        id: localOnlyId,
        title: 'Local product',
        subtitle: '',
        category: 'Casual',
        price: 10,
        stock: 1,
        tag: '',
        primaryImage: '',
        secondaryImage: '',
      ),
    );

    try {
      appData.mergeRemoteCatalog([
        ProductItem(
          id: 'PRD-001',
          title: 'Server product update',
          subtitle: '',
          category: 'Casual',
          price: 20,
          stock: 2,
          tag: '',
          primaryImage: '',
          secondaryImage: '',
        ),
        ProductItem(
          id: partnerProductId,
          title: 'Partner product',
          subtitle: '',
          category: 'Casual',
          price: 30,
          stock: 3,
          tag: '',
          primaryImage: '',
          secondaryImage: '',
        ),
      ]);

      expect(
        appData.products
            .where((product) => product.id == 'PRD-001')
            .single
            .title,
        'Server product update',
      );
      expect(
        appData.products.where((product) => product.id == partnerProductId),
        hasLength(1),
      );
      expect(
        appData.products.any((product) => product.id == localOnlyId),
        isTrue,
      );
    } finally {
      appData.mergeRemoteCatalog(originalProducts);
      appData.deleteProductByAdmin(localOnlyId);
    }
  });
}
