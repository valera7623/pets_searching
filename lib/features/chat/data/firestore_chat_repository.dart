import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:searching_for_pets/core/backend/firebase_bootstrap.dart';
import 'package:searching_for_pets/core/backend/firebase_collections.dart';
import 'package:searching_for_pets/core/backend/firebase_photo_storage.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_message.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_thread.dart';
import 'package:searching_for_pets/features/chat/domain/repositories/chat_repository.dart';
import 'package:uuid/uuid.dart';

class FirestoreChatRepository implements ChatRepository {
  FirestoreChatRepository({this.photos = const FirebasePhotoStorage()});

  final FirebasePhotoStorage photos;
  final _uuid = const Uuid();

  CollectionReference<Map<String, dynamic>> get _threads =>
      FirebaseFirestore.instance.collection(FirebaseCollections.threads);

  @override
  Stream<List<ChatThread>> watchThreads(String userId) {
    if (!FirebaseBootstrap.isReady || userId.isEmpty) {
      return Stream.value(const []);
    }
    late StreamController<List<ChatThread>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? asParticipant;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? asAuthor;
    QuerySnapshot<Map<String, dynamic>>? participantSnap;
    QuerySnapshot<Map<String, dynamic>>? authorSnap;

    void emit() {
      if (controller.isClosed) return;
      final byId = <String, ChatThread>{};
      for (final snap in [participantSnap, authorSnap]) {
        if (snap == null) continue;
        for (final doc in snap.docs) {
          byId[doc.id] = _threadFrom(doc.id, doc.data(), userId);
        }
      }
      final items = byId.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      controller.add(items);
    }

    controller = StreamController<List<ChatThread>>(
      onListen: () {
        asParticipant = _threads
            .where('participantId', isEqualTo: userId)
            .snapshots()
            .listen(
              (snapshot) {
                participantSnap = snapshot;
                emit();
              },
              onError: (Object error, StackTrace stackTrace) {
                debugPrint('Список чатов недоступен: $error\n$stackTrace');
              },
            );
        asAuthor = _threads
            .where('authorId', isEqualTo: userId)
            .snapshots()
            .listen(
              (snapshot) {
                authorSnap = snapshot;
                emit();
              },
              onError: (Object error, StackTrace stackTrace) {
                debugPrint(
                  'Список чатов автора недоступен: $error\n$stackTrace',
                );
              },
            );
      },
      onCancel: () async {
        await asParticipant?.cancel();
        await asAuthor?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String threadId) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (!FirebaseBootstrap.isReady || threadId.isEmpty || userId == null) {
      return Stream.value(const []);
    }
    late StreamController<List<ChatMessage>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subscription;
    var hasSnapshot = false;
    controller = StreamController<List<ChatMessage>>(
      onListen: () {
        subscription = _threads
            .doc(threadId)
            .collection(FirebaseCollections.messages)
            .where('visibleTo', arrayContains: userId)
            .snapshots()
            .listen(
              (snapshot) {
                hasSnapshot = true;
                if (controller.isClosed) return;
                final items = [
                  for (final doc in snapshot.docs)
                    _messageFrom(doc.id, threadId, doc.data()),
                ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
                controller.add(items);
              },
              onError: (Object error, StackTrace stackTrace) {
                debugPrint('История чата недоступна: $error\n$stackTrace');
                if (!hasSnapshot && !controller.isClosed) {
                  controller.add(const []);
                }
              },
            );
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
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
    final id = '$announcementId::$participantId';
    final ref = _threads.doc(id);
    final existing = await ref.get();
    if (!existing.exists) {
      await ref.set({
        'announcementId': announcementId,
        'authorId': authorId,
        'participantId': participantId,
        'authorName': peerName,
        'participantName': participantName,
        'announcementTitle': announcementTitle,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': null,
      });
    }
    final data =
        existing.data() ??
        {
          'announcementId': announcementId,
          'authorId': authorId,
          'participantId': participantId,
          'authorName': peerName,
          'participantName': participantName,
          'announcementTitle': announcementTitle,
          'updatedAt': Timestamp.now(),
        };
    return _threadFrom(id, data, participantId);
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
    if (!FirebaseBootstrap.isReady) return;
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null || userId.isEmpty) {
      throw StateError('Войдите в аккаунт');
    }
    final doc = _threads.doc(threadId).collection(FirebaseCollections.messages).doc(messageId);
    final snapshot = await doc.get();
    if (!snapshot.exists) return;
    final senderId = snapshot.data()?['senderId'];
    if (senderId != userId) {
      throw StateError('Удалить можно только своё сообщение');
    }
    await doc.delete();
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
    final visibleTo = await _visibleTo(threadId, senderId);
    final messages = _threads
        .doc(threadId)
        .collection(FirebaseCollections.messages);
    await messages.add({
      'senderId': senderId,
      'text': trimmed.isEmpty ? null : trimmed,
      'imageUrl': storedImage.isEmpty ? null : storedImage,
      'createdAt': FieldValue.serverTimestamp(),
      'visibleTo': visibleTo,
    });
    await _threads.doc(threadId).set({
      'lastMessage': trimmed.isEmpty ? 'Фото' : trimmed,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<List<String>> _visibleTo(String threadId, String senderId) async {
    final ids = <String>{senderId};
    try {
      final data = (await _threads.doc(threadId).get()).data();
      for (final id in [data?['authorId'], data?['participantId']]) {
        if (id is String && id.isNotEmpty) ids.add(id);
      }
    } on Object catch (error) {
      debugPrint('[Firebase] Участники чата не прочитаны: $error');
    }
    return ids.toList();
  }

  ChatThread _threadFrom(String id, Map<String, dynamic> data, String userId) {
    final authorId = data['authorId'] as String? ?? '';
    final authorName = data['authorName'] as String? ?? 'Автор';
    final participantName =
        data['participantName'] as String? ?? 'Пользователь';
    return ChatThread(
      id: id,
      announcementId: data['announcementId'] as String? ?? '',
      authorId: authorId,
      participantId: data['participantId'] as String? ?? '',
      peerName: userId == authorId ? participantName : authorName,
      announcementTitle: data['announcementTitle'] as String? ?? '',
      updatedAt: _date(data['updatedAt']),
      lastMessage: data['lastMessage'] as String?,
    );
  }

  ChatMessage _messageFrom(
    String id,
    String threadId,
    Map<String, dynamic> data,
  ) {
    final text = data['text'] as String?;
    final image = data['imageUrl'] as String?;
    return ChatMessage(
      id: id,
      threadId: threadId,
      senderId: data['senderId'] as String? ?? '',
      text: (text == null || text.isEmpty) ? null : text,
      imageUrl: (image == null || image.isEmpty) ? null : image,
      createdAt: _date(data['createdAt']),
    );
  }

  DateTime _date(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is String) return DateTime.parse(value).toUtc();
    return DateTime.now().toUtc();
  }
}
