import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/features/announcements/data/local/memory_announcement_repository.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/auth/data/local_auth_repository.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';
import 'package:searching_for_pets/features/chat/data/memory_chat_repository.dart';
import 'package:searching_for_pets/features/chat/presentation/providers/chat_providers.dart';
import 'package:searching_for_pets/features/chat/presentation/screens/chat_thread_screen.dart';

void main() {
  testWidgets('сообщение появляется в переписке с автором', (tester) async {
    final chats = MemoryChatRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(chats),
          authRepositoryProvider.overrideWithValue(LocalAuthRepository.demo()),
          announcementRepositoryProvider.overrideWithValue(
            MemoryAnnouncementRepository(),
          ),
        ],
        child: const MaterialApp(
          home: ChatThreadScreen(
            announcementId: 'seed-husky',
            authorId: 'user-maria',
            authorName: 'Мария Лебедева',
            announcementTitle: 'Потерялось: Сибирский хаски',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Мария Лебедева'), findsOneWidget);
    expect(find.text('Потерялось: Сибирский хаски'), findsOneWidget);
    expect(
      find.text('Напишите автору. Здесь можно отправить текст или фото.'),
      findsOneWidget,
    );

    await tester.showKeyboard(find.byKey(const Key('chat-input')));
    tester.testTextInput.enterText('Здравствуйте');
    await tester.pump();
    await tester.tap(find.byKey(const Key('send-message')));
    await tester.pump();

    expect(find.text('Здравствуйте'), findsOneWidget);
    final threads = await tester.runAsync(
      () => chats.watchThreads('demo-user').first,
    );
    expect(threads!.single.lastMessage, 'Здравствуйте');
  });
}
