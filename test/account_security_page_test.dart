import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitmatch_ai_flutter/data/services/app_data.dart';
import 'package:fitmatch_ai_flutter/ui/security/account_security_page.dart';

void main() {
  testWidgets('account security page shows account and security sections',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AccountSecurityPage()),
    );

    expect(find.text('Akun dan Keamanan'), findsOneWidget);
    expect(find.text('AKUN'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('KEAMANAN'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Metode Verifikasi'), findsOneWidget);
    expect(find.text('Riwayat Log In'), findsOneWidget);
  });

  testWidgets('profile name can be edited from account security',
      (tester) async {
    final originalName = AppData.I.name;
    final originalStyle = AppData.I.style;

    await tester.pumpWidget(
      const MaterialApp(home: AccountSecurityPage()),
    );

    await tester.tap(find.text('Profil Saya'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nama Baru');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(AppData.I.name, 'Nama Baru');

    AppData.I.saveProfile(originalName, originalStyle);
  });

  testWidgets('username edit is available and uses the account username',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AccountSecurityPage()),
    );

    await tester.tap(find.text('Username'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah username'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'maula_adiba',
    );
  });

  testWidgets('phone update explains Firebase verification requirement',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AccountSecurityPage()),
    );

    await tester.tap(find.text('No. Handphone'));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi nomor telepon'), findsOneWidget);
    expect(find.textContaining('Firebase Authentication'), findsOneWidget);
  });
}
