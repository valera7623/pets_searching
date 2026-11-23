/// Общий признак, что сервер объявлений доступен.
/// Пока он выключен, карта и лента читают локальный кэш.
abstract final class AppBackend {
  static const baseUrl = 'https://aigardener.com.ru/pets';
  static bool isReady = false;
}
