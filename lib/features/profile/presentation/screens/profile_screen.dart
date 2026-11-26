import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/core/backend/notification_preference.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/core/theme/theme_settings.dart';
import 'package:searching_for_pets/core/utils/formatters.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';
import 'package:searching_for_pets/shared/widgets/animal_photo.dart';
import 'package:searching_for_pets/shared/widgets/swipe_to_delete.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppColors.bind(context);
    final user = ref.watch(currentUserProvider);
    final announcements =
        ref.watch(announcementsProvider).asData?.value ?? const [];
    final mine = [
      for (final item in announcements)
        if (user != null && item.authorId == user.id) item,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.mossSoft,
                  child: Text(
                    (user?.name.isNotEmpty ?? false) ? user!.name[0] : '?',
                    style: TextStyle(
                      color: AppColors.moss,
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Гость',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      if (user?.phone != null)
                        Text(user!.phone!, style: TextStyle(color: AppColors.ink)),
                      if (user?.email != null)
                        Text(user!.email!, style: TextStyle(color: AppColors.ink)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (user == null)
            FilledButton(
              onPressed: () => context.push('/auth'),
              child: const Text('Войти'),
            )
          else ...[
            OutlinedButton(
              onPressed: () => context.push('/auth'),
              child: const Text('Изменить профиль'),
            ),
            TextButton(
              onPressed: () async {
                await ref.read(authRepositoryProvider).signOut();
                if (context.mounted) context.go('/auth');
              },
              child: const Text('Выйти'),
            ),
            if (AppBackend.isReady)
              ListenableBuilder(
                listenable: pushSettings,
                builder: (context, _) {
                  return SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Уведомления'),
                    subtitle: const Text(
                      'Новые сообщения и отклики на объявления',
                    ),
                    value: pushSettings.enabled,
                    onChanged: (value) => pushSettings.setEnabled(value),
                  );
                },
              ),
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.privacy_tip_outlined, color: AppColors.moss),
            title: const Text('Политика данных'),
            subtitle: const Text(
              'Что остаётся на телефоне и что уходит на сервер',
            ),
            trailing: Icon(Icons.chevron_right, color: AppColors.ink),
            onTap: () => context.push('/data-policy'),
          ),
          ListenableBuilder(
            listenable: themeSettings,
            builder: (context, _) {
              return SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Тёмная тема'),
                subtitle: const Text('Тёмный фон для ленты, карты и чата'),
                value: themeSettings.dark,
                onChanged: themeSettings.setDark,
              );
            },
          ),
          const SizedBox(height: 20),
          const Text(
            'Мои объявления',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          if (mine.isEmpty)
            Text(
              'Пока пусто. Опубликованные объявления появятся здесь.',
              style: TextStyle(color: AppColors.ink.withValues(alpha: 0.65)),
            )
          else
            for (final item in mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SwipeToDelete(
                  itemKey: ValueKey('profile-${item.id}'),
                  enabled: true,
                  confirmMessage:
                      'Объявление «${item.title}» будет удалено без возможности восстановления.',
                  onDelete: () =>
                      ref.read(announcementRepositoryProvider).delete(item.id),
                  child: ListTile(
                    tileColor: AppColors.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: AppColors.line),
                    ),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: AnimalPhoto(
                          source: item.photoUrls.isEmpty
                              ? null
                              : item.photoUrls.first,
                          species: item.animal.species,
                        ),
                      ),
                    ),
                    title: Text(item.title),
                    subtitle: Text(
                      '${item.location.districtLabel} · ${formatAnnouncementDate(item.createdAt)}',
                    ),
                    onTap: () => context.push('/announcements/${item.id}'),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
