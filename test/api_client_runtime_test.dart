import 'package:test/test.dart';

import 'package:room_tro_manager/services/api_client.dart';

void main() {
  test('ApiClient can reach backend health endpoint', () async {
    final client = ApiClient();

    final response = await client.get('/health', token: '');

    expect(response['success'], true);
    expect(response['message'], 'Room tro manager backend is running');
  });
}