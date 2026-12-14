import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Selected bottom-navigation tab:
/// 0 Home, 1 Services, 2 Applications, 3 Profile.
class CustomerTab extends Notifier<int> {
  @override
  int build() => 0;

  void set(int index) => state = index;
}

final customerTabProvider = NotifierProvider<CustomerTab, int>(CustomerTab.new);
