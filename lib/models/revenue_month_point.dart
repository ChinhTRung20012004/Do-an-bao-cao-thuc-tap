class RevenueMonthPoint {
  const RevenueMonthPoint({required this.label, required this.amount});

  final String label;
  final double amount;

  factory RevenueMonthPoint.fromJson(Map<String, dynamic> json) {
    return RevenueMonthPoint(
      label: json['label']?.toString() ?? '',
      amount: json['amount'] is num
          ? (json['amount'] as num).toDouble()
          : double.tryParse(json['amount']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'amount': amount,
    };
  }
}