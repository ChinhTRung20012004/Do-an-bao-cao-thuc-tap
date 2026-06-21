class TenantInvoiceItem {
  const TenantInvoiceItem({
    required this.id,
    required this.month,
    required this.amount,
    required this.detail,
    required this.status,
  });

  final String id;
  final String month;
  final String amount;
  final String detail;
  final String status;

  bool get isPaid => status == 'da_thu' || status == 'paid';

  factory TenantInvoiceItem.fromJson(Map<String, dynamic> json) {
    return TenantInvoiceItem(
      id: json['id']?.toString() ?? '',
      month: json['month']?.toString() ?? '',
      amount: json['amount']?.toString() ?? '',
      detail: json['detail']?.toString() ?? json['room_name']?.toString() ?? '',
      status: json['status']?.toString() ?? 'chua_thu',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'month': month,
      'amount': amount,
      'detail': detail,
      'status': status,
    };
  }
}