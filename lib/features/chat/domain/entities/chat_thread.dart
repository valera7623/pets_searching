class ChatThread {
  const ChatThread({
    required this.id,
    required this.announcementId,
    required this.authorId,
    required this.participantId,
    required this.peerName,
    required this.announcementTitle,
    required this.updatedAt,
    this.lastMessage,
  });

  final String id;
  final String announcementId;
  final String authorId;
  final String participantId;
  final String peerName;
  final String announcementTitle;
  final DateTime updatedAt;
  final String? lastMessage;

  ChatThread copyWith({
    DateTime? updatedAt,
    String? lastMessage,
    bool clearLastMessage = false,
  }) {
    return ChatThread(
      id: id,
      announcementId: announcementId,
      authorId: authorId,
      participantId: participantId,
      peerName: peerName,
      announcementTitle: announcementTitle,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMessage: clearLastMessage ? null : (lastMessage ?? this.lastMessage),
    );
  }
}
