import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/core/theme/theme_preference_stub.dart'
    if (dart.library.io) 'package:searching_for_pets/core/theme/theme_preference_io.dart';

/// Светлая или тёмная палитра. Сохраняется на устройстве.
class ThemeSettings extends ChangeNotifier {
  bool dark = false;

  Future<void> load() async {
    dark = await readDarkThemePreference();
    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    if (dark == value) return;
    dark = value;
    notifyListeners();
    await writeDarkThemePreference(value);
  }
}

final themeSettings = ThemeSettings();
