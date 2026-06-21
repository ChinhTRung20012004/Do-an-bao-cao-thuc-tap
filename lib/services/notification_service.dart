import 'api_client.dart';

class NotificationService {
  NotificationService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> getNotifications() => _client.get('/tenant/notifications');

  Future<Map<String, dynamic>> markAsRead(int id) => _client.put('/tenant/notifications/$id/read');
}
