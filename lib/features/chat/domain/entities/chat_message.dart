class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.createdAt,
    this.text,
    this.imageUrl,
  });

  final String id;
  final String threadId;
  final String senderId;
  final String? text;
  final String? imageUrl;
  final DateTime createdAt;
}
