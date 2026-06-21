import 'api_client.dart';

class TenantService {
  TenantService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> getTenants() => _client.get('/tenants');

  Future<Map<String, dynamic>> getTenantById(int id) => _client.get('/tenants/$id');

  Future<Map<String, dynamic>> getMyRoom() => _client.get('/tenant/room');

  Future<Map<String, dynamic>> getMyContract() => _client.get('/tenant/contract');

  Future<Map<String, dynamic>> getMyProfile() => _client.get('/tenant/profile');

  Future<Map<String, dynamic>> getMyInvoices() => _client.get('/tenant/invoices');

  Future<Map<String, dynamic>> getCurrentRoom() => _client.get('/tenant/room');

  Future<Map<String, dynamic>> getInvoices() => _client.get('/tenant/invoices');

  Future<Map<String, dynamic>> payInvoice(int id) => _client.post('/tenant/invoices/$id/pay');

  Future<Map<String, dynamic>> getNotifications() => _client.get('/tenant/notifications');

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _client.put(
      '/tenant/password',
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }
}