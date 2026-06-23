import 'package:flutter_riverpod/flutter_riverpod.dart';

class NavState {
  final int selectedIndex;
  final bool isPlayerExpanded;

  NavState({
    required this.selectedIndex,
    required this.isPlayerExpanded,
  });

  NavState copyWith({
    int? selectedIndex,
    bool? isPlayerExpanded,
  }) {
    return NavState(
      selectedIndex: selectedIndex ?? this.selectedIndex,
      isPlayerExpanded: isPlayerExpanded ?? this.isPlayerExpanded,
    );
  }
}

class NavNotifier extends StateNotifier<NavState> {
  NavNotifier() : super(NavState(selectedIndex: 0, isPlayerExpanded: false));

  void setTab(int index) {
    state = state.copyWith(selectedIndex: index);
  }

  void setPlayerExpanded(bool expanded) {
    state = state.copyWith(isPlayerExpanded: expanded);
  }
}

final navProvider = StateNotifierProvider<NavNotifier, NavState>((ref) {
  return NavNotifier();
});
