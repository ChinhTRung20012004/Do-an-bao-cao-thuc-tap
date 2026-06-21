class Tenant {
  const Tenant({
    required this.id,
    required this.name,
    required this.phone,
    required this.room,
    required this.contractStart,
    required this.contractEnd,
    required this.history,
  });

  final String id;
  final String name;
  final String phone;
  final String room;
  final String contractStart;
  final String contractEnd;
  final String history;

  factory Tenant.fromJson(Map<String, dynamic> json) {
    return Tenant(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['tenant_name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? json['tenant_phone']?.toString() ?? '',
      room: json['room']?.toString() ?? json['room_name']?.toString() ?? '',
      contractStart: json['contractStart']?.toString() ?? json['contract_start']?.toString() ?? '',
      contractEnd: json['contractEnd']?.toString() ?? json['contract_end']?.toString() ?? '',
      history: json['history']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'room': room,
      'contractStart': contractStart,
      'contractEnd': contractEnd,
      'history': history,
    };
  }
}