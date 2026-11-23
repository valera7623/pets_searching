import 'package:searching_for_pets/features/chat/domain/entities/chat_message.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_thread.dart';

abstract class ChatRepository {
  Stream<List<ChatThread>> watchThreads(String userId);

  Stream<List<ChatMessage>> watchMessages(String threadId);

  Future<ChatThread> openForAnnouncement({
    required String announcementId,
    required String authorId,
    required String participantId,
    required String peerName,
    String participantName = '',
    required String announcementTitle,
  });

  Future<void> sendMessage({
    required String threadId,
    required String senderId,
    String? text,
    String? imageUrl,
  });

  /// Удаляет своё сообщение. Чужие сервер/репозиторий отклонят.
  Future<void> deleteMessage({
    required String threadId,
    required String messageId,
  });

  Future<void> sendText({
    required String threadId,
    required String senderId,
    required String text,
  }) {
    return sendMessage(threadId: threadId, senderId: senderId, text: text);
  }

  Future<void> sendImage({
    required String threadId,
    required String senderId,
    required String imageUrl,
  }) {
    return sendMessage(
      threadId: threadId,
      senderId: senderId,
      imageUrl: imageUrl,
    );
  }
}
