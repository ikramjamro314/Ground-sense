import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/app/theme.dart';
import 'package:groundsense/core/constants/app_strings.dart';
import 'package:groundsense/features/auth/screens/operator_login_screen.dart';
import 'package:groundsense/features/auth/screens/welcome_screen.dart';
import 'package:groundsense/features/auth/widgets/groundsense_logo.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: child,
      ),
    );
  }

  group('WelcomeScreen Tests', () {
    testWidgets('renders all Welcome elements correctly', (tester) async {
      await tester.pumpWidget(buildTestableWidget(const WelcomeScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(GroundSenseLogo), findsOneWidget);
      expect(find.text(AppStrings.welcomeTitle), findsOneWidget);
      expect(find.text(AppStrings.welcomeSubtitle), findsOneWidget);
      expect(find.text(AppStrings.welcomeGetStarted), findsOneWidget);
      expect(find.text(AppStrings.welcomeLoginAsOperator), findsOneWidget);
    });
  });

  group('OperatorLoginScreen Tests', () {
    testWidgets('renders all Operator Login elements correctly', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableWidget(const OperatorLoginScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(GroundSenseLogo), findsOneWidget);
      expect(find.text(AppStrings.operatorLoginTitle), findsOneWidget);
      expect(find.text(AppStrings.operatorLoginSubtitle), findsOneWidget);
      expect(find.text(AppStrings.emailLabel), findsOneWidget);
      expect(find.text(AppStrings.passwordLabel), findsOneWidget);
      expect(find.text(AppStrings.loginButton), findsOneWidget);
      expect(find.text(AppStrings.operatorLoginFooter), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    });

    testWidgets('toggling password visibility changes obscure state', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableWidget(const OperatorLoginScreen()));
      await tester.pumpAndSettle();

      final toggleIcon = find.byIcon(Icons.visibility_outlined);
      expect(toggleIcon, findsOneWidget);

      await tester.tap(toggleIcon);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });
  });
}
