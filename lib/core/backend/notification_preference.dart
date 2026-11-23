import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/core/backend/notification_preference_stub.dart'
    if (dart.library.io) 'package:searching_for_pets/core/backend/notification_preference_io.dart';

export 'package:searching_for_pets/core/backend/notification_preference_stub.dart'
    if (dart.library.io) 'package:searching_for_pets/core/backend/notification_preference_io.dart';

class PushSettings extends ChangeNotifier {
  bool enabled = true;

  /// Вызывается после переключателя в профиле.
  static Future<void> Function(bool enabled)? onChanged;

  Future<void> load() async {
    enabled = await readNotificationPreference();
    notifyListeners();
  }

  void apply(bool value) {
    enabled = value;
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    enabled = value;
    notifyListeners();
    await writeNotificationPreference(value);
    await onChanged?.call(value);
  }
}

final pushSettings = PushSettings();
