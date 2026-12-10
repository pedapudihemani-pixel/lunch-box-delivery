import 'package:dabbawala_delivery/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Lunch Box Vizag Partner app transitions splash -> login -> OTP -> back to login',
    (tester) async {
      await tester.pumpWidget(const DabbaGoPartnerApp());
      await tester.pump();

      // Advance past splash fallback timeout directly to Login (no onboarding).
      await tester.pump(const Duration(milliseconds: 6700));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back!'), findsOneWidget);
      expect(find.text('SEND OTP'), findsOneWidget);

      // Enter 10-digit mobile number and proceed to OTP screen.
      await tester.enterText(find.byType(TextField).first, '9876543210');
      await tester.pump();
      await tester.tap(find.text('SEND OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Verify OTP'), findsOneWidget);

      // Press AppBar back button -> returns cleanly to Login screen.
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back!'), findsOneWidget);
    },
  );
}
