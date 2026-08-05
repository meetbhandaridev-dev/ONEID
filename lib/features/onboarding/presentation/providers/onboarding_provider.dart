import 'package:flutter_riverpod/flutter_riverpod.dart';

final onboardingProvider = NotifierProvider<OnboardingNotifier, int>(
  OnboardingNotifier.new,
);

class OnboardingNotifier extends Notifier<int> {
  static const int totalPages = 3;

  @override
  int build() => 0;

  void updatePage(int index) {
    state = index;
  }

  void nextPage() {
    if (state < totalPages - 1) {
      state++;
    }
  }

  void previousPage() {
    if (state > 0) {
      state--;
    }
  }

  void skip() {
    state = totalPages - 1;
  }

  bool get isLastPage => state == totalPages - 1;
}
