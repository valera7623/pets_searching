import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/core/backend/api_client.dart';
import 'package:searching_for_pets/core/backend/api_photo_storage.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_message.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_thread.dart';
import 'package:searching_for_pets/features/chat/domain/repositories/chat_repository.dart';
import 'package:uuid/uuid.dart';

class HttpChatRepository implements ChatRepository {
  HttpChatRepository({this.client = const ApiClient(), ApiPhotoStorage? photos})
    : photos = photos ?? const ApiPhotoStorage();

  final ApiClient client;
  final ApiPhotoStorage photos;
  final _uuid = const Uuid();

  @override
  Stream<List<ChatThread>> watchThreads(String userId) {
    if (!AppBackend.isReady || userId.isEmpty) return Stream.value(const []);
    return _poll(() async {
      final decoded = await client.send('GET', '/threads');
      if (decoded is! List) return const <ChatThread>[];
      return [
        for (final item in decoded)
          if (item is Map) _thread(Map<String, dynamic>.from(item)),
      ];
    });
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String threadId) {
    if (!AppBackend.isReady || threadId.isEmpty) return Stream.value(const []);
    final path = '/threads/${Uri.encodeComponent(threadId)}/messages';
    return _poll(() async {
      final decoded = await client.send('GET', path);
      if (decoded is! List) return const <ChatMessage>[];
      return [
        for (final item in decoded)
          if (item is Map) _message(Map<String, dynamic>.from(item)),
      ];
    });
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
    final decoded = await client.send(
      'POST',
      '/threads',
      body: {
        'announcementId': announcementId,
        'authorId': authorId,
        'participantId': participantId,
        'authorName': peerName,
        'participantName': participantName,
        'announcementTitle': announcementTitle,
      },
    );
    return _thread(Map<String, dynamic>.from(decoded as Map));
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
    await client.send(
      'DELETE',
      '/threads/${Uri.encodeComponent(threadId)}/messages/${Uri.encodeComponent(messageId)}',
    );
  }

  @override
  Future<void> sendMessage({
    required String threadId,
    required String senderId,
    String? text,
    String? imageUrl,
  }) async {
    final trimmed = text?.trim() ?? '';
    final image = imageUrl?.trim() ?? '';
    if (trimmed.isEmpty && image.isEmpty) return;
    var storedImage = image;
    if (image.isNotEmpty &&
        !image.startsWith('http://') &&
        !image.startsWith('https://')) {
      storedImage = await photos.upload(
        path: 'chats/$senderId/${_uuid.v4()}.jpg',
        source: image,
      );
    }
    await client.send(
      'POST',
      '/threads/${Uri.encodeComponent(threadId)}/messages',
      body: {
        'text': trimmed.isEmpty ? null : trimmed,
        'imageUrl': storedImage.isEmpty ? null : storedImage,
      },
    );
  }

  Stream<List<T>> _poll<T>(Future<List<T>> Function() load) {
    late StreamController<List<T>> controller;
    Timer? timer;
    var closed = false;

    Future<void> tick() async {
      try {
        final items = await load();
        if (!closed) controller.add(items);
      } on Object catch (error, stackTrace) {
        debugPrint('Чат с сервера не получен: $error\n$stackTrace');
      }
    }

    controller = StreamController<List<T>>(
      onListen: () {
        tick();
        timer = Timer.periodic(const Duration(seconds: 6), (_) => tick());
      },
      onCancel: () {
        closed = true;
        timer?.cancel();
      },
    );
    return controller.stream;
  }

  ChatThread _thread(Map<String, dynamic> data) {
    return ChatThread(
      id: data['id'] as String? ?? '',
      announcementId: data['announcementId'] as String? ?? '',
      authorId: data['authorId'] as String? ?? '',
      participantId: data['participantId'] as String? ?? '',
      peerName: data['peerName'] as String? ?? 'Пользователь',
      announcementTitle: data['announcementTitle'] as String? ?? '',
      lastMessage: data['lastMessage'] as String?,
      updatedAt: DateTime.tryParse(data['updatedAt'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }

  ChatMessage _message(Map<String, dynamic> data) {
    final text = data['text'] as String?;
    final image = data['imageUrl'] as String?;
    return ChatMessage(
      id: data['id'] as String? ?? '',
      threadId: data['threadId'] as String? ?? '',
      senderId: data['senderId'] as String? ?? '',
      text: (text == null || text.isEmpty) ? null : text,
      imageUrl: (image == null || image.isEmpty) ? null : image,
      createdAt: DateTime.tryParse(data['createdAt'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}
