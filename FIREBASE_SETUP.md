# Подключение Firebase к «Поиску животных»

Пока в `lib/firebase_options.dart` стоят заглушки `ВСТАВЬТЕ`, приложение не вызывает Firebase и показывает локальный кэш. После шагов ниже вход, объявления и чаты идут в ваш проект. Если сервер недоступен, кэш по-прежнему открывается.

Пакет Android: `ru.pets.search.searching_for_pets`.  
Идентификатор iOS, если будете собирать iPhone: `ru.pets.search.searchingForPets`.

## 1. Консоль Firebase

1. Откройте [Firebase Console](https://console.firebase.google.com/) и создайте проект. Имя любое, например `poisk-zhivotnyh`. Google Analytics можно не включать.
2. **Authentication → Sign-in method → Email/Password** — включите только первый переключатель, без ссылок на вход.
3. **Firestore Database → Create database**. Регион лучше `eur3` (Европа). Режим production: доступ сразу закрыт правилами. Режим test на 30 дней открывает базу всем, его для этого приложения не используйте.
4. **Storage → Get started**. Тот же регион. Начальные правила потом заменятся файлом из репозитория.
5. **Project settings → Your apps → Add app → Android**.
   - Package name: `ru.pets.search.searching_for_pets`
   - Прозвище: `Поиск животных`
   - SHA-1 для входа по почте не нужен. Он понадобится только если позже включите вход через Google.
6. Скачивать `google-services.json` вручную не обязательно: это сделает `flutterfire configure`. Если скачаете сами, положите файл в `android/app/google-services.json`. Приложение читает ключи из `lib/firebase_options.dart`, а не из Gradle.

## 2. FlutterFire

Команды в PowerShell из папки проекта `C:\Users\valer\AndroidStudioProjects\searching_for_pets`. Flutter для этого приложения — `C:\flutter-3.50.0`.

```powershell
C:\flutter-3.50.0\bin\dart pub global activate flutterfire_cli
```

`flutterfire` и `firebase` ставятся в каталоги, которых нет в PATH. Вызывайте их полным именем. Firebase CLI уже установлен, версия 15.37.0. Если команды нет, повторите установку:

```powershell
& "C:\Program Files\nodejs\npm.cmd" install -g firebase-tools
```

Дальше в том же окне командной строки. `set PATH` действует только до его закрытия и подключает Dart из Flutter 3.50: без этого `flutterfire.bat` пишет, что `dart` не найден.

```bat
cd /d C:\Users\valer\AndroidStudioProjects\searching_for_pets
set PATH=C:\flutter-3.50.0\bin;C:\Program Files\nodejs;%PATH%
C:\Users\valer\AppData\Roaming\npm\firebase.cmd login
C:\Users\valer\AppData\Local\Pub\Cache\bin\flutterfire.bat configure --platforms=android --android-package-name=ru.pets.search.searching_for_pets
```

`firebase login` открывает браузер. `flutterfire configure` спрашивает проект и перезаписывает `lib/firebase_options.dart` настоящими `apiKey`, `appId`, `projectId`. Класс остаётся `DefaultFirebaseOptions`. Заглушек `ВСТАВЬТЕ` в файле быть не должно.

Для iOS и веба добавьте платформы:

```bat
C:\Users\valer\AppData\Local\Pub\Cache\bin\flutterfire.bat configure --platforms=android,ios,web --android-package-name=ru.pets.search.searching_for_pets --ios-bundle-id=ru.pets.search.searchingForPets
```

Проверка: в `lib/firebase_options.dart` у Android-конфигурации `projectId` совпадает с id проекта в консоли.

## 3. Правила

В репозитории уже лежат правила, которые совпадают с кодом:

- объявления читает любой вошедший, создаёт и меняет только автор, `authorId` сменить нельзя;
- профиль пишет только владелец документа `users/{uid}`;
- переписку читают и обновляют только автор объявления и собеседник;
- сообщение создаёт участник переписки, в `visibleTo` есть его uid;
- фото в Storage: `announcements/{uid}/{id объявления}/...` и `chats/{uid}/...`, писать можно только в свою папку, файл до 8 МБ и только изображение.

Опубликовать из той же папки:

```bat
cd /d C:\Users\valer\AndroidStudioProjects\searching_for_pets
set PATH=C:\flutter-3.50.0\bin;C:\Program Files\nodejs;%PATH%
C:\Users\valer\AppData\Roaming\npm\firebase.cmd login
C:\Users\valer\AppData\Roaming\npm\firebase.cmd use --add
C:\Users\valer\AppData\Roaming\npm\firebase.cmd deploy --only firestore:rules,storage
```

`firebase use --add` привязывает каталог к проекту и создаёт `.firebaserc`. Файл `firebase.json` уже указывает на `firebase/firestore.rules` и `firebase/storage.rules`.

Через консоль, если CLI не ставите: **Firestore → Rules**, вставьте содержимое `firebase/firestore.rules`, **Publish**. Затем **Storage → Rules**, вставьте `firebase/storage.rules`, **Publish**.

## 4. Запуск и проверка

Запустите приложение из Android Studio на устройстве. В консоли Run должна появиться строка:

```text
[Firebase] Инициализация успешна. projectId=...
```

Дальше:

1. Открывается экран входа, а не карта с демо-пользователем.
2. Регистрация создаёт документ в `users`.
3. Новое объявление появляется в `announcements` и на карте.
4. «Написать» создаёт `threads` и вложенные `messages`.
5. Кнопка «Отметить: нашлось» меняет `status` на `resolved` только у автора.

Если ключей нет или сеть пропала на старте, в логе будет `[Firebase] Ключи не заданы` или `[Firebase] Недоступен`, и приложение останется на локальном кэше.
