import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/backend/app_backend.dart';
import 'package:searching_for_pets/core/theme/app_colors.dart';
import 'package:searching_for_pets/features/announcements/presentation/providers/announcements_provider.dart';
import 'package:searching_for_pets/features/auth/presentation/providers/auth_providers.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_message.dart';
import 'package:searching_for_pets/features/chat/domain/entities/chat_thread.dart';
import 'package:searching_for_pets/features/chat/presentation/providers/chat_providers.dart';
import 'package:searching_for_pets/shared/widgets/animal_photo.dart';
import 'package:searching_for_pets/shared/widgets/swipe_to_delete.dart';

class ChatThreadScreen extends ConsumerStatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.announcementId,
    required this.authorId,
    required this.authorName,
    required this.announcementTitle,
    this.participantId = '',
  });

  final String announcementId;
  final String authorId;
  final String authorName;
  final String announcementTitle;
  final String participantId;

  @override
  ConsumerState<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends ConsumerState<ChatThreadScreen> {
  final _text = TextEditingController();
  final _picker = ImagePicker();
  ChatThread? _thread;
  Uint8List? _pendingPhoto;
  bool _opening = true;
  bool _sending = false;
  String? _error;
  final _hiddenMessageIds = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() {
        _opening = false;
        _error = 'Войдите, чтобы написать автору';
      });
      return;
    }
    final announcement = ref.read(
      announcementByIdProvider(widget.announcementId),
    );
    final authorId = widget.authorId.isNotEmpty
        ? widget.authorId
        : announcement?.authorId ?? '';
    final authorName = widget.authorName.isNotEmpty
        ? widget.authorName
        : announcement?.authorName ?? 'Автор';
    final title = widget.announcementTitle.isNotEmpty
        ? widget.announcementTitle
        : announcement?.title ?? '';
    if (authorId.isEmpty) {
      setState(() {
        _opening = false;
        _error = 'Не удалось открыть переписку';
      });
      return;
    }
    try {
      final thread = await ref
          .read(chatRepositoryProvider)
          .openForAnnouncement(
            announcementId: widget.announcementId,
            authorId: authorId,
            participantId: widget.participantId.isNotEmpty
                ? widget.participantId
                : user.id,
            peerName: authorName,
            participantName: user.name,
            announcementTitle: title,
          );
      if (!mounted) return;
      setState(() {
        _thread = thread;
        _opening = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _opening = false;
        _error = 'Не удалось открыть переписку. Проверьте интернет.';
      });
    }
  }

  Future<void> _pickPhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 60,
      maxWidth: 1280,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() => _pendingPhoto = bytes);
  }

  Future<void> _send() async {
    final thread = _thread;
    final user = ref.read(currentUserProvider);
    final text = _text.text.trim();
    final photo = _pendingPhoto;
    if (thread == null || user == null) return;
    if (text.isEmpty && photo == null) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(
            threadId: thread.id,
            senderId: user.id,
            text: text,
            imageUrl: photo == null
                ? null
                : 'data:image/jpeg;base64,${base64Encode(photo)}',
          );
      if (!mounted) return;
      _text.clear();
      setState(() => _pendingPhoto = null);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось отправить сообщение. Проверьте интернет.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppColors.bind(context);
    final thread = _thread;
    final userId = ref.watch(currentUserProvider)?.id;
    final messages = ref.watch(chatMessagesProvider(thread?.id ?? ''));
    final title = thread?.announcementTitle ?? widget.announcementTitle;
    final name = thread?.peerName ?? widget.authorName;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name.isEmpty ? 'Сообщение' : name),
            if (title.isNotEmpty)
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink.withValues(alpha: 0.6),
                ),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          Material(
            color: AppColors.mossSoft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.phonelink_lock,
                    size: 16,
                    color: AppColors.moss,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppBackend.isReady
                          ? 'Сообщения сохраняются в переписке и остаются после перезапуска.'
                          : 'Сообщения остаются на устройстве: сервер сейчас недоступен.',
                      style: TextStyle(
                        color: AppColors.ink.withValues(alpha: 0.75),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _messagesBody(messages, userId)),
          if (_pendingPhoto != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _pendingPhoto!,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton(
                        tooltip: 'Убрать фото',
                        onPressed: () => setState(() => _pendingPhoto = null),
                        icon: const Icon(Icons.cancel, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Отправить фото',
                    onPressed: _sending ? null : _pickPhoto,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                  ),
                  Expanded(
                    child: TextField(
                      key: const Key('chat-input'),
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Сообщение',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  IconButton(
                    key: const Key('send-message'),
                    tooltip: 'Отправить',
                    onPressed: _sending ? null : _send,
                    icon: Icon(Icons.send, color: AppColors.moss),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messagesBody(AsyncValue<List<ChatMessage>> messages, String? userId) {
    if (_opening) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text(_error!));
    return messages.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('$error')),
      data: (raw) {
        final items = [
          for (final message in raw)
            if (!_hiddenMessageIds.contains(message.id)) message,
        ];
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Напишите автору. Здесь можно отправить текст или фото.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.ink.withValues(alpha: 0.65)),
              ),
            ),
          );
        }
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final message = items[items.length - 1 - index];
            final mine = message.senderId == userId;
            return SwipeToDelete(
              itemKey: ValueKey('msg-${message.id}'),
              enabled: mine && _thread != null,
              confirmMessage: 'Сообщение будет удалено у обоих участников.',
              onDelete: () async {
                final threadId = _thread?.id;
                if (threadId == null) return;
                await ref.read(chatRepositoryProvider).deleteMessage(
                      threadId: threadId,
                      messageId: message.id,
                    );
                if (mounted) {
                  setState(() => _hiddenMessageIds.add(message.id));
                }
              },
              child: _MessageBubble(message: message, mine: mine),
            );
          },
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('HH:mm').format(message.createdAt.toLocal());
    final background = mine ? AppColors.bubble : AppColors.card;
    final foreground = mine ? Colors.white : AppColors.ink;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: mine ? null : Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.imageUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 180,
                  width: 240,
                  child: AnimalPhoto(source: message.imageUrl),
                ),
              ),
              if (message.text != null) const SizedBox(height: 8),
            ],
            if (message.text != null)
              Text(
                message.text!,
                style: TextStyle(color: foreground, height: 1.3),
              ),
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                color: foreground.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
