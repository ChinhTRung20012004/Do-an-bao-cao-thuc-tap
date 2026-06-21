class Bill {
  Bill({
    required this.id,
    required this.room,
    required this.amount,
    required this.dueDate,
    required this.description,
    required this.isPaid,
  });

  final String id;
  final String room;
  final int amount;
  final String dueDate;
  final String description;
  bool isPaid;

  factory Bill.fromJson(Map<String, dynamic> json) {
    return Bill(
      id: json['id']?.toString() ?? '',
      room: json['room']?.toString() ?? json['room_name']?.toString() ?? '',
      amount: json['amount'] is num
          ? (json['amount'] as num).toInt()
          : int.tryParse(json['amount']?.toString() ?? '') ?? 0,
      dueDate: json['dueDate']?.toString() ?? json['month']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      isPaid: json['isPaid'] == true || json['status']?.toString() == 'da_thu',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room': room,
      'amount': amount,
      'dueDate': dueDate,
      'description': description,
      'isPaid': isPaid,
    };
  }
}