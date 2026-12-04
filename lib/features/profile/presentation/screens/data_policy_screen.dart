import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/constants/app_constants.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class DataPolicyScreen extends StatelessWidget {
  const DataPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    AppColors.bind(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Политика данных')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Актуально на ${AppConstants.privacyPolicyUpdated}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 16),
          for (final section in dataPolicySections) ...[
            Text(
              section.title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(section.body, style: const TextStyle(height: 1.4, fontSize: 16)),
            const SizedBox(height: 20),
          ],
          const Text(
            'Контакт',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
          ),
          const SizedBox(height: 8),
          const SelectableText(
            AppConstants.privacyContactEmail,
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            key: const Key('open-privacy-url'),
            onPressed: () => _open(AppConstants.privacyPolicyUrl),
            child: const Text('Открыть в браузере'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('request-account-deletion'),
            onPressed: () => _open(
              'mailto:${AppConstants.privacyContactEmail}?subject=${Uri.encodeComponent('Удаление аккаунта «Поиск животных»')}',
            ),
            child: const Text('Запросить удаление аккаунта'),
          ),
        ],
      ),
    );
  }

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class DataPolicySection {
  const DataPolicySection(this.title, this.body);

  final String title;
  final String body;
}

const dataPolicySections = <DataPolicySection>[
  DataPolicySection(
    'Кто обрабатывает данные',
    'Приложение «Поиск животных», пакет ru.pets.search.searching_for_pets. Сервер приложения: https://aigardener.com.ru/pets. По вопросам обработки и удаления данных напишите на valera7623@gmail.com.',
  ),
  DataPolicySection(
    'Какие данные обрабатываются',
    'При регистрации вы указываете имя, почту и пароль. Телефон необязателен и виден в ваших объявлениях. Пароль на сервере хранится только в виде хеша. Объявление содержит описание животного, фото, точку на карте и контакт. Сообщения чата и фото в переписке тоже хранятся на сервере, чтобы их видел собеседник. Если вы включили уведомления, на сервер сохраняется токен устройства для доставки сообщений. Геолокация телефона нужна, чтобы показать объявления рядом и посчитать расстояние: сама точка устройства на сервер как трек не отправляется. Точка, которую вы поставили в объявлении, публикуется вместе с ним. Подсказка породы сначала считается на телефоне. Если модель на устройстве не дала ответ и вы вошли в аккаунт, сжатое фото уходит на сервер приложения, а он передаёт его в Yandex Cloud, чтобы вернуть название породы. Тема оформления и фильтры карты сохраняются только на телефоне.',
  ),
  DataPolicySection(
    'Зачем нужны разрешения',
    'Камера и доступ к фото нужны, чтобы приложить снимок животного к объявлению или сообщению. Геолокация нужна для радиуса поиска и кнопки «Моё местоположение»; без неё карта и лента показывают все объявления. Уведомления нужны для новых сообщений и откликов и включаются в профиле. Интернет нужен для входа, публикации, чата и серверной подсказки породы. Объявления, уже сохранённые на телефоне, открываются без сети.',
  ),
  DataPolicySection(
    'Передача третьим лицам',
    'Рекламы в приложении нет. Firebase Analytics получает обезличенные сведения об использовании: запуски, экран и модель устройства. В аналитику не отправляются имя, почта, телефон, текст объявлений и фото. Фото уходит за пределы телефона, когда вы публикуете объявление, отправляете снимок в чат или запрашиваете серверную подсказку породы. В последнем случае сервер передаёт сжатый снимок в Yandex Cloud только чтобы получить текст ответа. Резервное копирование данных приложения отключено.',
  ),
  DataPolicySection(
    'Срок хранения и удаление',
    'Своё объявление и своё сообщение удаляются свайпом влево. Аккаунт можно удалить по запросу на valera7623@gmail.com: вместе с ним удаляются объявления, переписка и токен уведомлений. Удаление приложения стирает локальную копию и настройки с телефона, но не аккаунт на сервере, пока вы не запросите удаление. Срок хранения фото на стороне Yandex Cloud определяется правилами этого сервиса.',
  ),
  DataPolicySection(
    'Ограничение',
    'Подсказка породы не является ветеринарным заключением и не гарантирует, что животное найдётся. Объявления и сообщения пишут пользователи. Не передавайте через чат лишние данные и сверяйте породу самостоятельно.',
  ),
];
