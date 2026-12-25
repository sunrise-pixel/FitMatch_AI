import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitmatch_ai_flutter/ui/auth/login_screen.dart';

void main() {
  testWidgets('Google sign-in stays disabled without Firebase configuration',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    final button = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Lanjutkan dengan Google'),
        matching: find.byType(OutlinedButton),
      ),
    );

    expect(button.onPressed, isNull);
    expect(
      find.textContaining('menunggu konfigurasi Firebase'),
      findsOneWidget,
    );
  });
}
