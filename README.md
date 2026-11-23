# Поиск животных

Flutter-приложение для объявлений о потерявшихся и найденных животных.

Первый срез: структура, модели, навигация, карта с тестовыми точками и форма создания объявления. Форма пишет в локальный кэш (Isar на телефоне и десктопе, память в браузере) и не отправляет данные в Firebase.

```bash
export PATH="$HOME/sdk/flutter/bin:$PATH"
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d chrome
```

## Сборка Android в Android Studio (Windows)

Копия для Android Studio: `C:\Users\valer\AndroidStudioProjects\searching_for_pets`. Открывать корень проекта, не папку `android`. Для этого проекта стоит отдельный Flutter 3.50 (Dart 3.14) в `C:\flutter-3.50.0`. Общий `C:\flutter` (3.47) остаётся для остальных приложений.

Ключ подписи создаётся один раз. Файлы `*.jks` и `key.properties` в репозиторий не класть.

```bat
cd C:\Users\valer\AndroidStudioProjects\searching_for_pets\android
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias pets
```

Скопируйте `android\key.properties.example` в `android\key.properties` и впишите пароли. Пока файла нет, release подписывается debug-ключом.

```bat
cd C:\Users\valer\AndroidStudioProjects\searching_for_pets
C:\flutter-3.50.0\bin\flutter.bat pub get
C:\flutter-3.50.0\bin\flutter.bat build appbundle --release
```

Готовый файл: `build\app\outputs\bundle\release\app-release.aab`. Пакет: `ru.pets.search.searching_for_pets`.
