import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/features/auth/domain/models/app_user.dart';
import 'package:groundsense/features/auth/providers/auth_providers.dart';
import 'package:groundsense/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:groundsense/features/dashboard/widgets/ground_sense_bottom_bar.dart';

void main() {
  group('Auth Role Constraints Tests', () {
    test('Initial auth state has no authenticated user', () {
      final container = ProviderContainer();
      final authState = container.read(authViewModelProvider);

      expect(authState.isAuthenticated, isFalse);
      expect(authState.user, isNull);
      expect(authState.role, isNull);
      expect(container.read(isOperatorProvider), isFalse);
      expect(container.read(isViewerProvider), isFalse);
    });

    test('enterAsViewer assigns UserRole.viewer', () async {
      final container = ProviderContainer();
      final vm = container.read(authViewModelProvider.notifier);

      final success = await vm.enterAsViewer();

      expect(success, isTrue);
      final authState = container.read(authViewModelProvider);
      expect(authState.isAuthenticated, isTrue);
      expect(authState.role, UserRole.viewer);
      expect(authState.isViewer, isTrue);
      expect(authState.isOperator, isFalse);
      expect(container.read(isViewerProvider), isTrue);
      expect(container.read(isOperatorProvider), isFalse);
    });

    test('loginAsOperator assigns UserRole.operator', () async {
      final container = ProviderContainer();
      final vm = container.read(authViewModelProvider.notifier);

      final success = await vm.loginAsOperator(
        'operator@groundsense.app',
        'operator123',
      );

      expect(success, isTrue);
      final authState = container.read(authViewModelProvider);
      expect(authState.isAuthenticated, isTrue);
      expect(authState.role, UserRole.operator);
      expect(authState.isOperator, isTrue);
      expect(authState.isViewer, isFalse);
      expect(container.read(isOperatorProvider), isTrue);
      expect(container.read(isViewerProvider), isFalse);
    });

    test('Viewer role bottom bar only has 4 items (no Profile/Menu)', () {
      expect(GroundSenseBottomBar.viewerItems.length, 4);
      final labels =
          GroundSenseBottomBar.viewerItems.map((e) => e.label).toList();
      expect(labels, contains('Home'));
      expect(labels, contains('Field Map'));
      expect(labels, contains('Readings'));
      expect(labels, contains('Criteria'));
      expect(labels.contains('Menu'), isFalse);
    });

    test('Operator role bottom bar has all 5 items', () {
      expect(GroundSenseBottomBar.operatorItems.length, 5);
      final labels =
          GroundSenseBottomBar.operatorItems.map((e) => e.label).toList();
      expect(labels, contains('Menu'));
    });

    test('logout resets user session to null', () async {
      final container = ProviderContainer();
      final vm = container.read(authViewModelProvider.notifier);

      await vm.loginAsOperator('operator@groundsense.app', 'operator123');
      expect(container.read(authViewModelProvider).isAuthenticated, isTrue);

      await vm.logout();
      expect(container.read(authViewModelProvider).isAuthenticated, isFalse);
      expect(container.read(authViewModelProvider).user, isNull);
    });
  });
}
