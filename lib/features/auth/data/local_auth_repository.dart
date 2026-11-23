import 'dart:async';

import 'package:searching_for_pets/features/auth/domain/auth_failure.dart';
import 'package:searching_for_pets/features/auth/domain/entities/user_profile.dart';
import 'package:searching_for_pets/features/auth/domain/repositories/auth_repository.dart';

class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository([UserProfile? initial]) : _user = initial;

  /// Только для тестов. Приложение больше не входит этим пользователем.
  factory LocalAuthRepository.demo() => LocalAuthRepository(demoUser);

  UserProfile? _user;
  final _updates = StreamController<UserProfile?>.broadcast();

  @override
  UserProfile? get currentUser => _user;

  @override
  Stream<UserProfile?> watchUser() async* {
    yield _user;
    yield* _updates.stream;
  }

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) {
    throw AuthFailure(
      'Сервер недоступен. Вход сейчас невозможен, сохранённые объявления остаются на устройстве.',
    );
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) {
    throw AuthFailure('Сервер недоступен. Регистрация сейчас невозможна.');
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    String? phone,
  }) async {
    final current = _user;
    if (current == null) {
      throw AuthFailure('Сначала войдите в аккаунт.');
    }
    final profile = UserProfile(
      id: current.id,
      name: name.trim(),
      phone: _blankToNull(phone),
      email: current.email,
      photoUrl: current.photoUrl,
    );
    _user = profile;
    _updates.add(profile);
    return profile;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _updates.add(null);
  }

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
