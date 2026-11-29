import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../viewmodels/onboarding_viewmodel.dart';
import 'onboarding_page.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // final prefsAsync = ref.watch(sharedPrefsProvider);
    // return prefsAsync.when(
    //   loading: () => const AppScaffold(body: LoadingIndicator()),
    //   error: (_, __) =>
    //       _ErrorScaffold(onRetry: () => ref.invalidate(sharedPrefsProvider)),
    //   data: (prefs) {
    //     final seen = prefs.getBool('onboarding_seen_v1') ?? false;
    //     if (seen) {
    //       WidgetsBinding.instance.addPostFrameCallback((_) {
    //         if (!mounted) return;
    //         context.go('/dashboard');
    //       });
    //     }

    final state = ref.watch(onboardingViewModelProvider);
    final vm = ref.read(onboardingViewModelProvider.notifier);

    ref.listen(onboardingViewModelProvider, (prev, next) {
      if (next.completed) context.go('/dashboard');
    });

    const pages = [
      OnboardingPage(
        icon: Icons.sensors,
        title: AppStrings.onboardingTitle1,
        subtitle: AppStrings.onboardingBody1,
      ),
      OnboardingPage(
        icon: Icons.map_outlined,
        title: AppStrings.onboardingTitle2,
        subtitle: AppStrings.onboardingBody2,
      ),
      OnboardingPage(
        icon: Icons.analytics_outlined,
        title: AppStrings.onboardingTitle3,
        subtitle: AppStrings.onboardingBody3,
      ),
    ];

    final isLast = state.pageIndex == pages.length - 1;

    return AppScaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () async {
              await vm.complete();
            },
            child: const Text(AppStrings.onboardingSkip),
          ),
        ],
      ),
      body: FadeIn(
        duration: const Duration(milliseconds: 420),
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: vm.setPage,
                children: pages,
              ),
            ),
            _DotsIndicator(length: pages.length, activeIndex: state.pageIndex),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 26),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    if (isLast) {
                      await vm.complete();
                      return;
                    }
                    await _controller.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  child: Text(
                    isLast
                        ? AppStrings.onboardingGetStarted
                        : AppStrings.onboardingNext,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DotsIndicator extends StatelessWidget {
  final int length;
  final int activeIndex;

  const _DotsIndicator({required this.length, required this.activeIndex});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (i) {
        final active = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 5),
          width: active ? 18 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? AppColors.accent : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(99),
          ),
        );
      }),
    );
  }
}


