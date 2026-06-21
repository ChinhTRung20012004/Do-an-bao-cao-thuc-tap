import 'api_client.dart';

class RoomService {
  RoomService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> getRooms() => _client.get('/rooms');

  Future<Map<String, dynamic>> createRoom({
    required String name,
    required num price,
    String? status,
    String? description,
  }) {
    return _client.post(
      '/rooms',
      body: {
        'name': name,
        'price': price,
        if (status != null) 'status': status,
        if (description != null) 'description': description,
      },
    );
  }

  Future<Map<String, dynamic>> updateRoom({
    required int id,
    String? name,
    num? price,
    String? status,
    String? description,
  }) {
    return _client.put(
      '/rooms/$id',
      body: {
        if (name != null) 'name': name,
        if (price != null) 'price': price,
        if (status != null) 'status': status,
        if (description != null) 'description': description,
      },
    );
  }

  Future<Map<String, dynamic>> deleteRoom(int id) => _client.delete('/rooms/$id');
}