class AdminTransaction {
  const AdminTransaction({
    required this.id,
    required this.owner,
    required this.tenant,
    required this.date,
    required this.amount,
    required this.description,
  });

  final String id;
  final String owner;
  final String tenant;
  final String date;
  final int amount;
  final String description;

  factory AdminTransaction.fromJson(Map<String, dynamic> json) {
    return AdminTransaction(
      id: json['id']?.toString() ?? '',
      owner: json['owner']?.toString() ?? '',
      tenant: json['tenant']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      amount: json['amount'] is num
          ? (json['amount'] as num).toInt()
          : int.tryParse(json['amount']?.toString() ?? '') ?? 0,
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner': owner,
      'tenant': tenant,
      'date': date,
      'amount': amount,
      'description': description,
    };
  }
}