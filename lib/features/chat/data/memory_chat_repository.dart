import 'dart:async';

import 'package:searching_for_pets/features/chat/domain/entities/chat_message.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_thread.dart';
import 'package:searching_for_pets/features/chat/domain/repositories/chat_repository.dart';
import 'package:uuid/uuid.dart';

class MemoryChatRepository implements ChatRepository {
  final List<ChatThread> _threads = [];
  final Map<String, List<ChatMessage>> _messages = {};
  final _threadUpdates = StreamController<void>.broadcast();
  final _messageUpdates = StreamController<String>.broadcast();
  final _uuid = const Uuid();

  List<ChatThread> _threadsFor(String userId) {
    final items = [
      for (final thread in _threads)
        if (thread.participantId == userId || thread.authorId == userId) thread,
    ];
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  void _emitThread() {
    if (!_threadUpdates.isClosed) _threadUpdates.add(null);
  }

  void _emitMessages(String threadId) {
    if (!_messageUpdates.isClosed) _messageUpdates.add(threadId);
  }

  @override
  Stream<List<ChatThread>> watchThreads(String userId) {
    late StreamController<List<ChatThread>> controller;
    StreamSubscription<void>? subscription;
    controller = StreamController<List<ChatThread>>(
      onListen: () {
        controller.add(_threadsFor(userId));
        subscription = _threadUpdates.stream.listen((_) {
          if (!controller.isClosed) controller.add(_threadsFor(userId));
        });
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String threadId) {
    late StreamController<List<ChatMessage>> controller;
    StreamSubscription<String>? subscription;
    controller = StreamController<List<ChatMessage>>(
      onListen: () {
        controller.add(_messagesOf(threadId));
        subscription = _messageUpdates.stream.listen((id) {
          if (id == threadId && !controller.isClosed) {
            controller.add(_messagesOf(threadId));
          }
        });
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  List<ChatMessage> _messagesOf(String threadId) {
    return List<ChatMessage>.unmodifiable(_messages[threadId] ?? const []);
  }

  @override
  Future<ChatThread> openForAnnouncement({
    required String announcementId,
    required String authorId,
    required String participantId,
    required String peerName,
    String participantName = '',
    required String announcementTitle,
  }) async {
    final _ = participantName;
    for (final thread in _threads) {
      if (thread.announcementId == announcementId &&
          thread.participantId == participantId) {
        return thread;
      }
    }
    final created = ChatThread(
      id: '$announcementId::$participantId',
      announcementId: announcementId,
      authorId: authorId,
      participantId: participantId,
      peerName: peerName,
      announcementTitle: announcementTitle,
      updatedAt: DateTime.now().toUtc(),
    );
    _threads.add(created);
    _messages[created.id] = [];
    _emitThread();
    return created;
  }

  @override
  Future<void> sendText({
    required String threadId,
    required String senderId,
    required String text,
  }) {
    return sendMessage(threadId: threadId, senderId: senderId, text: text);
  }

  @override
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

  @override
  Future<void> deleteMessage({
    required String threadId,
    required String messageId,
  }) async {
    final list = _messages[threadId];
    if (list == null) return;
    final index = list.indexWhere((item) => item.id == messageId);
    if (index < 0) return;
    list.removeAt(index);
    final threadIndex = _threads.indexWhere((thread) => thread.id == threadId);
    if (threadIndex >= 0) {
      final last = list.isEmpty ? null : list.last;
      _threads[threadIndex] = _threads[threadIndex].copyWith(
        lastMessage: last == null
            ? null
            : (last.text?.trim().isNotEmpty == true ? last.text : 'Фото'),
        updatedAt: last?.createdAt ?? DateTime.now().toUtc(),
        clearLastMessage: last == null,
      );
    }
    _emitMessages(threadId);
    _emitThread();
  }

  @override
  Future<void> sendMessage({
    required String threadId,
    required String senderId,
    String? text,
    String? imageUrl,
  }) async {
    final index = _threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0) {
      throw StateError('Переписка не найдена');
    }
    final trimmed = text?.trim() ?? '';
    final image = imageUrl?.trim() ?? '';
    if (trimmed.isEmpty && image.isEmpty) return;

    final message = ChatMessage(
      id: _uuid.v4(),
      threadId: threadId,
      senderId: senderId,
      text: trimmed.isEmpty ? null : trimmed,
      imageUrl: image.isEmpty ? null : image,
      createdAt: DateTime.now().toUtc(),
    );
    _messages.putIfAbsent(threadId, () => []).add(message);
    _threads[index] = _threads[index].copyWith(
      updatedAt: message.createdAt,
      lastMessage: trimmed.isEmpty ? 'Фото' : trimmed,
    );
    _emitMessages(threadId);
    _emitThread();
  }
}
