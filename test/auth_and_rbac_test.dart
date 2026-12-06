import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:gri_app/providers/gri_provider.dart';
import 'package:gri_app/screens/auth_forgot_password_screen.dart';
import 'package:gri_app/screens/auth_login_screen.dart';
import 'package:gri_app/screens/auth_register_screen.dart';

Widget _wrapWithProvider(Widget child, GriProvider provider) {
  return ChangeNotifierProvider<GriProvider>.value(
    value: provider,
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Authentication & RBAC Screens', () {
    testWidgets('AuthLoginScreen validates email and password', (tester) async {
      final provider = GriProvider();
      await tester.pumpWidget(_wrapWithProvider(const AuthLoginScreen(), provider));

      await tester.tap(find.text('Sign In'));
      await tester.pump();

      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('AuthRegisterScreen restricts public roles and validates password',
        (tester) async {
      final provider = GriProvider();
      await tester.pumpWidget(_wrapWithProvider(const AuthRegisterScreen(), provider));

      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Admin'), findsNothing);
      expect(find.text('COE Staff'), findsNothing);

      await tester.ensureVisible(find.text('Register Account'));
      await tester.tap(find.text('Register Account'));
      await tester.pump();

      expect(find.text('Full name is required'), findsOneWidget);
      expect(find.text('Enter a valid email address'), findsOneWidget);
    });

    testWidgets('AuthForgotPasswordScreen validates email input', (tester) async {
      final provider = GriProvider();
      await tester.pumpWidget(
        _wrapWithProvider(const AuthForgotPasswordScreen(), provider),
      );

      await tester.tap(find.text('Send Recovery Email'));
      await tester.pump();

      expect(find.text('Enter a valid email address'), findsOneWidget);
    });
  });
}
