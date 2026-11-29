import 'package:flutter_riverpod/flutter_riverpod.dart';

class OnboardingState {
  final int pageIndex;
  final bool completed;

  const OnboardingState({required this.pageIndex, required this.completed});

  OnboardingState copyWith({int? pageIndex, bool? completed}) =>
      OnboardingState(
        pageIndex: pageIndex ?? this.pageIndex,
        completed: completed ?? this.completed,
      );
}

class OnboardingViewModel extends StateNotifier<OnboardingState> {
  // static const _seenKey = 'onboarding_seen_v1';
  // final SharedPreferences _prefs;

  OnboardingViewModel()
    : super(const OnboardingState(pageIndex: 0, completed: false));

  // static Future<bool> hasSeen(SharedPreferences prefs) async =>
  //     prefs.getBool(_seenKey) ?? false;

  void setPage(int index) => state = state.copyWith(pageIndex: index);

  Future<void> complete() async {
    // await _prefs.setBool(_seenKey, true);
    state = state.copyWith(completed: true);
  }
}

// final sharedPrefsProvider = FutureProvider<SharedPreferences>((ref) async {
//   return SharedPreferences.getInstance();
// });

final onboardingViewModelProvider =
    StateNotifierProvider<OnboardingViewModel, OnboardingState>((ref) {
      // final prefsAsync = ref.watch(sharedPrefsProvider);
      // return prefsAsync.maybeWhen(
      //   data: (prefs) => OnboardingViewModel(prefs),
      //   orElse: () => throw StateError('SharedPreferences not ready'),
      // );
      return OnboardingViewModel();
    });
