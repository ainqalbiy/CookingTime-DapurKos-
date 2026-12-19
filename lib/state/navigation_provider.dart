import 'package:flutter/foundation.dart';

/// State navigasi utama: tab yang sedang aktif pada Bottom Navigation Bar.
class NavigationProvider extends ChangeNotifier {
  static const int home = 0;
  static const int search = 1;
  static const int favorite = 2;
  static const int profile = 3;

  int _currentIndex = home;

  int get currentIndex => _currentIndex;

  /// Berpindah ke tab [index] (gunakan konstanta di atas).
  void goTo(int index) {
    if (index == _currentIndex) return;
    _currentIndex = index;
    notifyListeners();
  }

  void goHome() => goTo(home);
}