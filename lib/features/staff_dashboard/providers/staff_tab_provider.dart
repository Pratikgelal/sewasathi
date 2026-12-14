import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Staff bottom navigation: 0 Dashboard, 1 Queue, 2 Profile.
class StaffTab extends Notifier<int> {
  @override
  int build() => 0;

  void set(int index) => state = index;
}

final staffTabProvider = NotifierProvider<StaffTab, int>(StaffTab.new);
