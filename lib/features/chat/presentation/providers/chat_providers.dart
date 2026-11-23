import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_message.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_thread.dart';
import 'package:searching_for_pets/features/chat/domain/repositories/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  throw StateError('ChatRepository должен быть переопределён в main');
});

final chatThreadsProvider = StreamProvider<List<ChatThread>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(chatRepositoryProvider).watchThreads(user.id);
});

final chatMessagesProvider = StreamProvider.family<List<ChatMessage>, String>((
  ref,
  threadId,
) {
  return ref.watch(chatRepositoryProvider).watchMessages(threadId);
});
