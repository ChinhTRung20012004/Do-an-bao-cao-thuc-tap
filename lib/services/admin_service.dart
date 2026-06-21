import 'api_client.dart';

class AdminService {
  AdminService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> getUsers() => _client.get('/admin/users');

  Future<Map<String, dynamic>> toggleLock(int id) => _client.put('/admin/users/$id/lock');

  Future<Map<String, dynamic>> toggleLockUser(int id) => toggleLock(id);

  Future<Map<String, dynamic>> resetPassword(int id, {String? newPassword}) {
    return _client.put(
      '/admin/users/$id/reset-password',
      body: {
        if (newPassword != null) 'newPassword': newPassword,
      },
    );
  }

  Future<Map<String, dynamic>> getStats() => _client.get('/admin/stats');

  Future<Map<String, dynamic>> getReports() => _client.get('/admin/reports');

  Future<Map<String, dynamic>> resolveReport(int id) => _client.put('/admin/reports/$id/resolve');

  Future<Map<String, dynamic>> sendNotification({
    required String title,
    required String message,
    String? targetRole,
    List<int>? userIds,
  }) {
    return _client.post(
      '/admin/notifications',
      body: {
        'title': title,
        'message': message,
        if (targetRole != null) 'targetRole': targetRole,
        if (userIds != null && userIds.isNotEmpty) 'userIds': userIds,
      },
    );
  }
}