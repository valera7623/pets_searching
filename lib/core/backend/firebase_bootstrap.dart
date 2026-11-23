import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/firebase_options.dart';

/// Точка входа Firebase.
///
/// [isReady] становится true только после успешного [Firebase.initializeApp].
/// Если проект не настроен или сервер недоступен, флаг остаётся false
/// и приложение продолжает работать на локальном кэше.
abstract final class FirebaseBootstrap {
  static bool isReady = false;

  static Future<void> initialize() async {
    final options = _readOptions();
    if (options == null) {
      isReady = false;
      debugPrint(
        '[Firebase] Ключи не заданы. Пока в lib/firebase_options.dart '
        'заглушки, приложение работает с локальным кэшем.',
      );
      return;
    }
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: options);
      }
      isReady = true;
      debugPrint(
        '[Firebase] Инициализация успешна. projectId=${options.projectId}, '
        'appId=${options.appId}',
      );
    } on Object catch (error, stackTrace) {
      isReady = false;
      debugPrint(
        '[Firebase] Недоступен, остаёмся на локальном кэше: $error\n$stackTrace',
      );
      return;
    }
    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );
    } on Object catch (error) {
      debugPrint('Локальный кэш Firestore не включился: $error');
    }
    try {
      await FirebaseMessaging.instance.requestPermission();
    } on Object catch (error) {
      debugPrint('Разрешение на уведомления не запрошено: $error');
    }
  }

  static FirebaseOptions? _readOptions() {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      final configured =
          options.apiKey.isNotEmpty &&
          options.appId.isNotEmpty &&
          options.projectId.isNotEmpty &&
          !options.apiKey.contains('ВСТАВЬТЕ') &&
          !options.projectId.contains('ВСТАВЬТЕ');
      return configured ? options : null;
    } on Object catch (error) {
      debugPrint('Параметры Firebase не прочитаны: $error');
      return null;
    }
  }
}
