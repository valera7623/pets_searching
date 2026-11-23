import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/features/auth/domain/entities/user_profile.dart';

/// Состояние входа для маршрутизатора. Обновляется репозиторием авторизации.
class AuthGate extends ChangeNotifier {
  UserProfile? user;

  void update(UserProfile? next) {
    if (user?.id == next?.id &&
        user?.name == next?.name &&
        user?.phone == next?.phone &&
        user?.email == next?.email) {
      return;
    }
    user = next;
    notifyListeners();
  }
}

final authGate = AuthGate();
