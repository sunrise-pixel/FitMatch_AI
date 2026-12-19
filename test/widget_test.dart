import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fitmatch_ai_flutter/main.dart';
import 'package:fitmatch_ai_flutter/data/services/app_data.dart';
import 'package:fitmatch_ai_flutter/data/services/auth_service.dart';
import 'package:fitmatch_ai_flutter/ui/try_on/background_removal.dart';

void main() {
  test('removes solid edge background while preserving enclosed white fabric',
      () {
    const width = 7;
    const height = 7;
    final pixels = Uint8List(width * height * 4);
    for (var index = 0; index < width * height; index++) {
      final offset = index * 4;
      pixels[offset] = 250;
      pixels[offset + 1] = 250;
      pixels[offset + 2] = 250;
      pixels[offset + 3] = 255;
    }
    for (var y = 2; y <= 4; y++) {
      for (var x = 2; x <= 4; x++) {
        if (x != 3 || y != 3) {
          final offset = (y * width + x) * 4;
          pixels[offset] = 120;
          pixels[offset + 1] = 120;
          pixels[offset + 2] = 120;
        }
      }
    }

    final removed = removeSolidBackgroundFromRgba(pixels, width, height);

    expect(removed, isTrue);
    expect(pixels[3], 0);
    expect(pixels[(3 * width + 3) * 4 + 3], 255);
    expect(pixels[(2 * width + 2) * 4 + 3], 255);
  });

  test('keeps the image unchanged when its corners are not uniform', () {
    const width = 4;
    const height = 4;
    final pixels = Uint8List(width * height * 4);
    for (var index = 0; index < width * height; index++) {
      final offset = index * 4;
      pixels[offset] = 255;
      pixels[offset + 1] = 255;
      pixels[offset + 2] = 255;
      pixels[offset + 3] = 255;
    }
    pixels[(width - 1) * 4] = 0;
    pixels[(height - 1) * width * 4] = 0;
    final original = List<int>.from(pixels);

    final removed = removeSolidBackgroundFromRgba(pixels, width, height);

    expect(removed, isFalse);
    expect(pixels, original);
  });

  test('demo user can log in with the expected role', () async {
    final error = await AuthService.instance.login(
      'demo@fitmatch.ai',
      'password123',
      expectedRole: 'user',
    );

    expect(error, isNull);
    expect(AuthService.instance.currentUser?.isAdmin, isFalse);
  });

  test('admin cannot log in through the user role', () async {
    final error = await AuthService.instance.login(
      'admin@fitmatch.ai',
      'admin123',
      expectedRole: 'user',
    );

    expect(error, isNotNull);
  });

  test('registration rejects invalid email', () async {
    final error = await AuthService.instance.register(
      name: 'Pengguna Baru',
      email: 'bukan-email',
      password: 'password123',
    );

    expect(error, 'Format email tidak valid.');
  });

  test('cart quantity cannot exceed stock', () {
    final data = AppData.I;
    data.clearCart();
    final product = data.products.first;

    data.addToCart(product.id, quantity: product.stock + 10);

    expect(data.cart.containsKey(product.id), isFalse);
  });

  test('cart purchase creates one order and decrements stock', () {
    final data = AppData.I;
    data.clearCart();
    final product = data.products.first;
    final initialStock = product.stock;
    data.addToCart(product.id, quantity: 2);

    final result = data.buyCartAtomic(paymentMethod: 'QRIS');

    expect(result, 'SUCCESS');
    expect(product.stock, initialStock - 2);
    expect(data.orders, isNotEmpty);
    expect(data.cart, isEmpty);
  });

  testWidgets('login screen is accessible', (tester) async {
    await tester.pumpWidget(const FitMatchApp());

    expect(find.text('Selamat Datang Kembali'), findsOneWidget);
    expect(find.text('Masuk Sebagai'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
