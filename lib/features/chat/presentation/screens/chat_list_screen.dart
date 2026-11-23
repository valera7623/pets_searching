import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/core/utils/formatters.dart';
import 'package:searching_for_pets/features/chat/presentation/chat_location.dart';
import 'package:searching_for_pets/features/chat/presentation/providers/chat_providers.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppColors.bind(context);
    final threads = ref.watch(chatThreadsProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                'Чаты',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                AppBackend.isReady ? 'Переписки сохраняются в аккаунте' : 'Сервер недоступен: переписка пока только на этом устройстве',
                style: TextStyle(color: AppColors.ink.withValues(alpha: 0.62)),
              ),
            ),
            Expanded(
              child: threads.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) =>
                    Center(child: Text('Не удалось открыть чаты\n$error')),
                data: (items) {
                  if (items.isEmpty) {
                    return _EmptyChats();
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final thread = items[index];
                      return Material(
                        color: AppColors.card,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(color: AppColors.line),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => context.push(
                            chatLocation(
                              announcementId: thread.announcementId,
                              authorId: thread.authorId,
                              authorName: thread.peerName,
                              title: thread.announcementTitle,
                              participantId: thread.participantId,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.mossSoft,
                                  foregroundColor: AppColors.moss,
                                  child: Text(
                                    thread.peerName.isEmpty
                                        ? '?'
                                        : thread.peerName[0],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        thread.peerName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        thread.announcementTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppColors.ink.withValues(
                                            alpha: 0.55,
                                          ),
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (thread.lastMessage != null)
                                        Text(
                                          thread.lastMessage!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _chatStamp(thread.updatedAt),
                                  style: TextStyle(
                                    color: AppColors.ink.withValues(alpha: 0.5),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChats extends StatelessWidget {
  const _EmptyChats();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              color: AppColors.moss,
              size: 36,
            ),
            const SizedBox(height: 12),
            const Text(
              'Пока нет переписок',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              AppBackend.isReady
                  ? 'Откройте объявление и нажмите «Написать».'
                  : 'Откройте объявление и нажмите «Написать». Сообщения не уходят на сервер.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.ink.withValues(alpha: 0.65)),
            ),
          ],
        ),
      ),
    );
  }
}

String _chatStamp(DateTime date) {
  final local = date.toLocal();
  return '${formatAnnouncementDate(local)}, ${DateFormat('HH:mm').format(local)}';
}
