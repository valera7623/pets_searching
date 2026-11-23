import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:searching_for_pets/app.dart';
import 'package:searching_for_pets/core/backend/api_client.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/core/backend/push_notifications.dart';
import 'package:searching_for_pets/core/theme/theme_settings.dart';
import 'package:searching_for_pets/features/announcements/data/caching_announcement_repository.dart';
import 'package:searching_for_pets/features/announcements/data/local/announcement_repository_factory.dart';
import 'package:searching_for_pets/features/announcements/data/remote/http_announcement_remote_data_source.dart';
import 'package:searching_for_pets/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/auth/data/http_auth_repository.dart';
import 'package:searching_for_pets/features/auth/data/local_auth_repository.dart';
import 'package:searching_for_pets/features/auth/domain/repositories/auth_repository.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';
import 'package:searching_for_pets/features/chat/data/http_chat_repository.dart';
import 'package:searching_for_pets/features/chat/data/memory_chat_repository.dart';
import 'package:searching_for_pets/features/chat/domain/repositories/chat_repository.dart';
import 'package:searching_for_pets/features/chat/presentation/providers/chat_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru');
  await themeSettings.load();
  await PushNotifications.attach();
  AppBackend.isReady = await const ApiClient().ping();

  final localAnnouncements = await openAnnouncementRepository(
    seedIfEmpty: !AppBackend.isReady,
  );
  final AnnouncementRepository announcements = AppBackend.isReady
      ? CachingAnnouncementRepository(
          local: localAnnouncements,
          remote: const HttpAnnouncementRemoteDataSource(),
        )
      : localAnnouncements;
  final AuthRepository auth = AppBackend.isReady
      ? await HttpAuthRepository.open()
      : LocalAuthRepository();
  final ChatRepository chats = AppBackend.isReady
      ? HttpChatRepository()
      : MemoryChatRepository();

  runApp(
    ProviderScope(
      overrides: [
        announcementRepositoryProvider.overrideWithValue(announcements),
        authRepositoryProvider.overrideWithValue(auth),
        chatRepositoryProvider.overrideWithValue(chats),
      ],
      child: const PetSearchApp(),
    ),
  );
}
