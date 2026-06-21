class TenantNotificationItem {
  TenantNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.isRead,
  });

  final String id;
  final String title;
  final String message;
  final String time;
  bool isRead;

  factory TenantNotificationItem.fromJson(Map<String, dynamic> json) {
    return TenantNotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      time: json['time']?.toString() ?? '',
      isRead: json['isRead'] == true || json['is_read'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'time': time,
      'isRead': isRead,
    };
  }
}