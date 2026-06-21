import 'api_client.dart';

class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? role,
  }) {
    final body = <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
    };

    if (phone != null) {
      body['phone'] = phone;
    }

    if (role != null) {
      body['role'] = role;
    }

    return _client.post(
      '/auth/register',
      body: body,
    );
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    required String role,
  }) {
    final body = <String, dynamic>{
      'email': email,
      'password': password,
      'role': role,
    };

    return _client.post(
      '/auth/login',
      body: body,
    );
  }
}