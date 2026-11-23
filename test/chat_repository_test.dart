import 'package:flutter_test/flutter_test.dart';
import 'package:searching_for_pets/features/chat/data/memory_chat_repository.dart';

void main() {
  test(
    'одна переписка на объявление, текст и фото остаются локально',
    () async {
      final repo = MemoryChatRepository();
      final opened = await repo.openForAnnouncement(
        announcementId: 'seed-husky',
        authorId: 'user-maria',
        participantId: 'demo-user',
        peerName: 'Мария Лебедева',
        announcementTitle: 'Хаски, Арбат',
      );
      final again = await repo.openForAnnouncement(
        announcementId: 'seed-husky',
        authorId: 'user-maria',
        participantId: 'demo-user',
        peerName: 'Мария Лебедева',
        announcementTitle: 'Хаски, Арбат',
      );
      expect(again.id, opened.id);

      final seen = <int>[];
      final subscription = repo
          .watchMessages(opened.id)
          .listen((items) => seen.add(items.length));
      await repo.sendText(
        threadId: opened.id,
        senderId: 'demo-user',
        text: '  Здравствуйте, это ваша собака?  ',
      );
      await repo.sendImage(
        threadId: opened.id,
        senderId: 'demo-user',
        imageUrl: 'data:image/jpeg;base64,abc',
      );
      await repo.sendMessage(
        threadId: opened.id,
        senderId: 'demo-user',
        text: '   ',
      );
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      final messages = await repo.watchMessages(opened.id).first;
      expect(messages.map((item) => item.text), [
        'Здравствуйте, это ваша собака?',
        null,
      ]);
      expect(messages.last.imageUrl, 'data:image/jpeg;base64,abc');
      expect(seen, containsAll([0, 1, 2]));

      final mine = await repo.watchThreads('demo-user').first;
      expect(mine, hasLength(1));
      expect(mine.single.lastMessage, 'Фото');
      expect(mine.single.peerName, 'Мария Лебедева');

      final authors = await repo.watchThreads('user-maria').first;
      expect(authors.single.id, opened.id);
      expect(await repo.watchThreads('someone-else').first, isEmpty);
    },
  );
}
