class AdminReport {
  AdminReport({
    required this.id,
    required this.postTitle,
    required this.reportedUser,
    required this.sender,
    required this.content,
    required this.status,
  });

  final String id;
  final String postTitle;
  final String reportedUser;
  final String sender;
  final String content;
  String status;

  factory AdminReport.fromJson(Map<String, dynamic> json) {
    return AdminReport(
      id: json['id']?.toString() ?? '',
      postTitle: json['postTitle']?.toString() ?? json['post_title']?.toString() ?? '',
      reportedUser: json['reportedUser']?.toString() ?? json['reported_user']?.toString() ?? '',
      sender: json['sender']?.toString() ?? json['reporter']?.toString() ?? '',
      content: json['content']?.toString() ?? json['reason']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Chờ xử lý',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postTitle': postTitle,
      'reportedUser': reportedUser,
      'sender': sender,
      'content': content,
      'status': status,
    };
  }
}