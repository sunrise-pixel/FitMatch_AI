import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fitmatch_ai_flutter/data/services/app_data.dart';
import 'package:fitmatch_ai_flutter/ui/profile/profile_page.dart';

void main() {
  final data = AppData.I;

  tearDown(() {
    for (final address in data.shippingAddresses.toList()) {
      data.removeShippingAddress(address.id);
    }
  });

  testWidgets('profile address setting opens an editable address book',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
    await tester.scrollUntilVisible(
      find.text('Alamat Saya'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Alamat Saya'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada alamat tersimpan'), findsOneWidget);
    await _addAddress(
      tester,
      recipient: 'Maula Adiba',
      phone: '08123456789',
      region: 'Bandung, Jawa Barat',
      details: 'Jl. Merdeka No. 10',
      postalCode: '40115',
    );
    expect(find.text('Maula Adiba'), findsOneWidget);
    expect(find.text('08123456789'), findsOneWidget);
    expect(find.text('Jl. Merdeka No. 10, 40115'), findsOneWidget);
    expect(data.shippingAddresses.single.isDefault, isTrue);

    await _addAddress(
      tester,
      recipient: 'Penerima Kantor',
      phone: '081298765432',
      region: 'Jakarta Selatan, DKI Jakarta',
      details: 'Gedung FitMatch Lantai 4',
      postalCode: '12190',
      label: 'Kantor',
    );
    expect(data.shippingAddresses, hasLength(2));
    expect(find.text('Jadikan Utama'), findsOneWidget);
    await tester.tap(find.text('Jadikan Utama'));
    await tester.pumpAndSettle();

    expect(
      data.shippingAddresses.singleWhere((address) => address.isDefault).id,
      data.shippingAddresses.last.id,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Ubah').last);
    await tester.pumpAndSettle();
    final recipientField = find.byKey(const Key('address-recipient'));
    await tester.ensureVisible(recipientField);
    await tester.enterText(recipientField, 'Penerima Kantor Baru');
    await tester.tap(find.text('Simpan Alamat'));
    await tester.pumpAndSettle();
    expect(find.text('Penerima Kantor Baru'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Hapus').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(data.shippingAddresses, hasLength(1));
    expect(data.shippingAddresses.single.isDefault, isTrue);
  });
}

Future<void> _addAddress(
  WidgetTester tester, {
  required String recipient,
  required String phone,
  required String region,
  required String details,
  required String postalCode,
  String label = 'Rumah',
}) async {
  await tester.tap(find.text('Tambah Alamat Baru'));
  await tester.pumpAndSettle();

  Future<void> fill(String key, String value) async {
    final field = find.byKey(Key(key));
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
  }

  await fill('address-recipient', recipient);
  await fill('address-phone', phone);
  await fill('address-region', region);
  await fill('address-details', details);
  await fill('address-postal-code', postalCode);
  await tester.tap(find.widgetWithText(ChoiceChip, label));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Simpan Alamat'));
  await tester.pumpAndSettle();
}
