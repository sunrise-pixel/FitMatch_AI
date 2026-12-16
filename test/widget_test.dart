import 'package:flutter_test/flutter_test.dart';
import 'package:fitmatch_ai_flutter/main.dart';
import 'package:fitmatch_ai_flutter/data/services/app_data.dart';
import 'package:fitmatch_ai_flutter/data/services/auth_service.dart';

void main() {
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
