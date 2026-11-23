import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/core/backend/auth_gate.dart';
import 'package:searching_for_pets/core/backend/firebase_collections.dart';
import 'package:searching_for_pets/features/auth/domain/auth_failure.dart';
import 'package:searching_for_pets/features/auth/domain/entities/user_profile.dart';
import 'package:searching_for_pets/features/auth/domain/repositories/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository._();

  static Future<FirebaseAuthRepository> open() async {
    final repository = FirebaseAuthRepository._();
    await repository._restore();
    return repository;
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final CollectionReference<Map<String, dynamic>> _users = FirebaseFirestore
      .instance
      .collection(FirebaseCollections.users);
  final _updates = StreamController<UserProfile?>.broadcast();
  UserProfile? _user;

  @override
  UserProfile? get currentUser => _user;

  @override
  Stream<UserProfile?> watchUser() async* {
    yield _user;
    yield* _updates.stream;
  }

  bool _ownWrite = false;

  Future<void> _restore() async {
    final current = _auth.currentUser;
    if (current != null) {
      _user = await _readProfile(current);
    }
    authGate.update(_user);
    _auth.authStateChanges().listen((user) async {
      if (_ownWrite) return;
      if (user == null) {
        _set(null);
        return;
      }
      if (_user?.id == user.uid) return;
      _set(await _readProfile(user));
    });
  }

  void _set(UserProfile? profile) {
    _user = profile;
    authGate.update(profile);
    if (!_updates.isClosed) _updates.add(profile);
  }

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      _ownWrite = true;
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw AuthFailure('Не удалось войти. Попробуйте ещё раз.');
      }
      final profile = await _readProfile(user);
      _set(profile);
      return profile;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_message(error));
    } on Object {
      throw AuthFailure('Нет соединения. Проверьте интернет.');
    } finally {
      _ownWrite = false;
    }
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.length < 2) {
      throw AuthFailure('Укажите имя');
    }
    try {
      _ownWrite = true;
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw AuthFailure('Не удалось создать аккаунт.');
      }
      await user.updateDisplayName(trimmedName);
      final profile = UserProfile(
        id: user.uid,
        name: trimmedName,
        phone: _blankToNull(phone),
        email: email.trim(),
      );
      await _users.doc(user.uid).set(_toMap(profile), SetOptions(merge: true));
      _set(profile);
      return profile;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_message(error));
    } on Object {
      throw AuthFailure('Нет соединения. Проверьте интернет.');
    } finally {
      _ownWrite = false;
    }
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    String? phone,
  }) async {
    final current = _user;
    final firebaseUser = _auth.currentUser;
    if (current == null || firebaseUser == null) {
      throw AuthFailure('Сначала войдите в аккаунт.');
    }
    final trimmedName = name.trim();
    if (trimmedName.length < 2) {
      throw AuthFailure('Укажите имя');
    }
    final profile = UserProfile(
      id: current.id,
      name: trimmedName,
      phone: _blankToNull(phone),
      email: current.email ?? firebaseUser.email,
      photoUrl: current.photoUrl,
    );
    try {
      await firebaseUser.updateDisplayName(trimmedName);
      await _users
          .doc(current.id)
          .set(_toMap(profile), SetOptions(merge: true));
    } on FirebaseException {
      throw AuthFailure(
        'Не удалось сохранить профиль. Изменения останутся после появления сети, если запись уже ушла в кэш.',
      );
    }
    _set(profile);
    return profile;
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _set(null);
  }

  Future<UserProfile> _readProfile(User user) async {
    try {
      final snapshot = await _users.doc(user.uid).get();
      final data = snapshot.data();
      if (data != null) {
        final name = (data['name'] as String?)?.trim();
        return UserProfile(
          id: user.uid,
          name: (name != null && name.isNotEmpty) ? name : _fallbackName(user),
          phone: _blankToNull(data['phone'] as String?),
          email: user.email ?? data['email'] as String?,
          photoUrl: data['photoUrl'] as String?,
        );
      }
    } on Object catch (error) {
      debugPrint('Профиль взят из аккаунта, Firestore недоступен: $error');
      return UserProfile(
        id: user.uid,
        name: _fallbackName(user),
        email: user.email,
      );
    }
    final profile = UserProfile(
      id: user.uid,
      name: _fallbackName(user),
      email: user.email,
    );
    try {
      await _users.doc(user.uid).set(_toMap(profile), SetOptions(merge: true));
    } on Object catch (error) {
      debugPrint('Документ пользователя не записан: $error');
    }
    return profile;
  }

  Map<String, dynamic> _toMap(UserProfile profile) {
    return {
      'name': profile.name,
      'phone': profile.phone,
      'email': profile.email,
      'photoUrl': profile.photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  String _fallbackName(User user) {
    final display = user.displayName?.trim();
    if (display != null && display.isNotEmpty) return display;
    final email = user.email;
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Пользователь';
  }

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  String _message(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'Проверьте адрес почты',
      'user-disabled' => 'Этот аккаунт отключён',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Неверная почта или пароль',
      'email-already-in-use' => 'Такая почта уже зарегистрирована',
      'weak-password' => 'Пароль должен быть не короче 6 символов',
      'network-request-failed' => 'Нет соединения. Проверьте интернет',
      'too-many-requests' => 'Слишком много попыток. Попробуйте позже',
      _ => 'Не удалось выполнить вход. Попробуйте ещё раз',
    };
  }
}
