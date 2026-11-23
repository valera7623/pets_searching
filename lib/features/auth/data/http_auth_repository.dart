import 'dart:async';
import 'dart:convert';

import 'package:searching_for_pets/core/backend/api_client.dart';
import 'package:searching_for_pets/core/backend/notification_preference.dart';
import 'package:searching_for_pets/core/backend/push_notifications.dart';
import 'package:searching_for_pets/core/backend/api_exception.dart';
import 'package:searching_for_pets/core/backend/auth_gate.dart';
import 'package:searching_for_pets/features/auth/data/session_store.dart';
import 'package:searching_for_pets/features/auth/domain/auth_failure.dart';
import 'package:searching_for_pets/features/auth/domain/entities/user_profile.dart';
import 'package:searching_for_pets/features/auth/domain/repositories/auth_repository.dart';

class HttpAuthRepository implements AuthRepository {
  HttpAuthRepository._() : client = const ApiClient();

  static Future<HttpAuthRepository> open() async {
    final repository = HttpAuthRepository._();
    await repository._restore();
    return repository;
  }

  final ApiClient client;
  final _updates = StreamController<UserProfile?>.broadcast();
  UserProfile? _user;

  @override
  UserProfile? get currentUser => _user;

  @override
  Stream<UserProfile?> watchUser() async* {
    yield _user;
    yield* _updates.stream;
  }

  Future<void> _restore() async {
    final raw = await readStoredSession();
    if (raw == null || raw.isEmpty) return;
    final stored = jsonDecode(raw);
    if (stored is! Map) return;
    ApiSession.token = stored['token'] as String?;
    final cached = stored['user'];
    try {
      final me = await client.send('GET', '/auth/me');
      _set(_profile(me));
      await PushNotifications.sync(_notificationsEnabled(me));
    } on ApiException {
      ApiSession.token = null;
      await writeStoredSession(null);
    } on Object {
      if (cached is Map) _set(_profile(cached));
    }
  }

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final decoded = await _call('POST', '/auth/login', {
      'email': email.trim(),
      'password': password,
    }, auth: false);
    return _accept(decoded);
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final decoded = await _call('POST', '/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'phone': phone,
    }, auth: false);
    return _accept(decoded);
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    String? phone,
  }) async {
    if (_user == null) throw AuthFailure('Сначала войдите в аккаунт.');
    final decoded = await _call('PATCH', '/auth/me', {
      'name': name.trim(),
      'phone': phone,
    });
    final profile = _profile(decoded);
    await _store(ApiSession.token, profile);
    _set(profile);
    return profile;
  }

  @override
  Future<void> signOut() async {
    await PushNotifications.unregister();
    ApiSession.token = null;
    await writeStoredSession(null);
    _set(null);
  }

  Future<UserProfile> _accept(dynamic decoded) async {
    if (decoded is! Map) throw AuthFailure('Сервер вернул неожиданный ответ');
    final token = decoded['token'] as String?;
    if (token == null || token.isEmpty) {
      throw AuthFailure('Сервер не выдал сессию');
    }
    ApiSession.token = token;
    final profile = _profile(decoded['user']);
    await _store(token, profile);
    _set(profile);
    await PushNotifications.sync(_notificationsEnabled(decoded['user']));
    return profile;
  }

  Future<dynamic> _call(
    String method,
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    try {
      return await client.send(method, path, body: body, auth: auth);
    } on ApiException catch (error) {
      throw AuthFailure(error.message);
    } on Object {
      throw AuthFailure('Сервер недоступен. Попробуйте ещё раз.');
    }
  }

  bool _notificationsEnabled(Object? value) {
    if (value is! Map) return pushSettings.enabled;
    final flag = value['notificationsEnabled'];
    if (flag is bool) return flag;
    if (flag is num) return flag != 0;
    return true;
  }

  UserProfile _profile(Object? value) {
    final json = value is Map ? Map<String, dynamic>.from(value) : const {};
    return UserProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      photoUrl: json['photoUrl'] as String?,
    );
  }

  Future<void> _store(String? token, UserProfile profile) {
    return writeStoredSession(
      jsonEncode({
        'token': token,
        'user': {
          'id': profile.id,
          'name': profile.name,
          'phone': profile.phone,
          'email': profile.email,
          'photoUrl': profile.photoUrl,
        },
      }),
    );
  }

  void _set(UserProfile? profile) {
    _user = profile;
    authGate.update(profile);
    if (!_updates.isClosed) _updates.add(profile);
  }
}
