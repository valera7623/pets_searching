import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Заготовки до команды `flutterfire configure`.
///
/// Команда заменяет этот файл целиком. Класс `DefaultFirebaseOptions` и
/// геттер `currentPlatform` нужно сохранить: их читает `FirebaseBootstrap`.
/// Пока в полях есть «ВСТАВЬТЕ», инициализация не вызывается.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return ios;
      default:
        throw UnsupportedError('Firebase для этой платформы не задан.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD6gVyvpEx20OETXsVUwAFLoyaUfgX8Li8',
    appId: '1:992055032992:android:e3f1d3f77f8ca1efceddc5',
    messagingSenderId: '992055032992',
    projectId: 'poisk-zhivotnyh',
    storageBucket: 'poisk-zhivotnyh.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'ВСТАВЬТЕ_API_KEY',
    appId: 'ВСТАВЬТЕ_APP_ID',
    messagingSenderId: 'ВСТАВЬТЕ_SENDER_ID',
    projectId: 'ВСТАВЬТЕ_PROJECT_ID',
    storageBucket: 'ВСТАВЬТЕ_PROJECT_ID.appspot.com',
    iosBundleId: 'ru.pets.search.searchingForPets',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'ВСТАВЬТЕ_API_KEY',
    appId: 'ВСТАВЬТЕ_APP_ID',
    messagingSenderId: 'ВСТАВЬТЕ_SENDER_ID',
    projectId: 'ВСТАВЬТЕ_PROJECT_ID',
    authDomain: 'ВСТАВЬТЕ_PROJECT_ID.firebaseapp.com',
    storageBucket: 'ВСТАВЬТЕ_PROJECT_ID.appspot.com',
  );
}
