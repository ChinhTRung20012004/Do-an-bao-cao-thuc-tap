import 'api_client.dart';

class SupportService {
  SupportService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> sendRequest({
    required String title,
    required String message,
  }) {
    return _client.post(
      '/tenant/support',
      body: {
        'title': title,
        'message': message,
      },
    );
  }
}
