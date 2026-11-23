String chatLocation({
  required String announcementId,
  required String authorId,
  required String authorName,
  required String title,
  String? participantId,
}) {
  return Uri(
    path: '/chats/$announcementId',
    queryParameters: {
      'authorId': authorId,
      'authorName': authorName,
      'title': title,
      if (participantId != null && participantId.isNotEmpty)
        'participantId': participantId,
    },
  ).toString();
}
