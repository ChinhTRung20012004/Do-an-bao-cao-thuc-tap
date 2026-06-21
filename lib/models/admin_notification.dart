class AdminNotification {
  const AdminNotification({
    required this.id,
    required this.title,
    required this.content,
    required this.audience,
    required this.sentAt,
  });

  final String id;
  final String title;
  final String content;
  final String audience;
  final String sentAt;

  factory AdminNotification.fromJson(Map<String, dynamic> json) {
    return AdminNotification(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? json['message']?.toString() ?? '',
      audience: json['audience']?.toString() ?? '',
      sentAt: json['sentAt']?.toString() ?? json['created_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'audience': audience,
      'sentAt': sentAt,
    };
  }
}