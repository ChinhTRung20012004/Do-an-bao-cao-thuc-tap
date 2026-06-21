class Room {
  const Room({
    required this.id,
    required this.name,
    required this.floor,
    required this.price,
    required this.status,
    required this.tenant,
    required this.description,
  });

  final String id;
  final String name;
  final String floor;
  final String price;
  final String status;
  final String tenant;
  final String description;

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      floor: json['floor']?.toString() ?? '',
      price: json['price']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      tenant: json['tenant']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'floor': floor,
      'price': price,
      'status': status,
      'tenant': tenant,
      'description': description,
    };
  }
}