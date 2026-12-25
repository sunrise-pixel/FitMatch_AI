import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitmatch_ai_flutter/data/services/app_data.dart';
import 'package:fitmatch_ai_flutter/data/country_names.dart';
import 'package:fitmatch_ai_flutter/ui/profile/profile_page.dart';

void main() {
  test('profile image can be changed and cleared', () {
    final originalImage = AppData.I.profileImageBytes;
    final imageBytes = Uint8List.fromList([1, 2, 3]);

    AppData.I.setProfileImage(imageBytes);
    expect(AppData.I.profileImageBytes, same(imageBytes));

    AppData.I.setProfileImage(null);
    expect(AppData.I.profileImageBytes, isNull);
    AppData.I.setProfileImage(originalImage);
  });

  test('language picker contains unique supported languages', () {
    expect(supportedLanguages, isNotEmpty);
    expect(supportedLanguages.toSet(), hasLength(supportedLanguages.length));
    expect(
      supportedLanguages,
      containsAll(['Bahasa Indonesia', 'English', 'Norwegian']),
    );
  });

  testWidgets('profile page shows the redesigned sections and edits the name',
      (tester) async {
    final originalName = AppData.I.name;
    final originalStyle = AppData.I.style;
    final originalLanguage = AppData.I.language;

    await tester.pumpWidget(
      const MaterialApp(home: ProfilePage()),
    );

    expect(find.text('Profil & Pengaturan'), findsOneWidget);
    expect(find.byTooltip('Ubah foto profil'), findsOneWidget);
    expect(find.text('Aktivitas Saya'), findsOneWidget);
    expect(find.text('Toko Saya'), findsOneWidget);
    expect(find.text('FitMatch AI'), findsNothing);
    expect(find.text('Saran Outfit'), findsNothing);
    expect(find.text('Lemari Virtual'), findsNothing);
    expect(find.text('Mix & Match'), findsNothing);

    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Nama Pengguna Baru');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Nama Pengguna Baru'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Pengaturan Akun & Preferensi'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Keamanan & Akun'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Bahasa'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Negara'), findsNothing);
    expect(find.text('Satuan Suhu'), findsNothing);
    expect(find.text('Mata Uang'), findsNothing);
    expect(find.text('Hari Awal Minggu'), findsNothing);
    expect(find.text('Pengaturan Saran Outfit'), findsNothing);
    await tester.tap(find.text('Bahasa'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Norwegian');
    await tester.pumpAndSettle();
    expect(find.text('Norwegian'), findsWidgets);
    await tester.tap(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.text('Norwegian'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Norwegian'), findsOneWidget);
    expect(AppData.I.language, 'Norwegian');

    await tester.scrollUntilVisible(
      find.text('Aplikasi Terhubung ke AI'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan Tata Letak'), findsNothing);
    expect(find.text('Asisten AI'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Layanan Pelanggan & Bantuan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Pusat Bantuan / FAQ'), findsOneWidget);

    AppData.I.saveProfile(originalName, originalStyle);
    AppData.I.setLanguage(originalLanguage);
  });

  testWidgets('security setting opens the account security page',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ProfilePage()),
    );

    await tester.scrollUntilVisible(
      find.text('Keamanan & Akun'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keamanan & Akun'));
    await tester.pumpAndSettle();

    expect(find.text('Akun dan Keamanan'), findsOneWidget);
    expect(find.text('Verifikasi Sidik Jari'), findsOneWidget);
  });
}
