import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import 'auth_session.dart';

class ApiClient {
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  Future<Map<String, String>> _headers({String? token}) async {
    final accessToken = token ?? await _readToken();

    final headers = <String, String>{
      'Content-Type': 'application/json',
    };

    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }

    return headers;
  }

  Future<String?> _readToken() async {
    try {
      final secureToken = await _secureStorage.read(key: 'auth_token');
      if (secureToken != null && secureToken.isNotEmpty) {
        return secureToken;
      }
    } catch (_) {
      // Fall back to SharedPreferences for tests or unsupported environments.
    }

    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<String?> readToken() => _readToken();

  Future<String?> readRole() async {
    try {
      final secureRole = await _secureStorage.read(key: 'user_role');
      if (secureRole != null && secureRole.isNotEmpty) {
        return secureRole;
      }
    } catch (_) {
      // Fall back to SharedPreferences for tests or unsupported environments.
    }

    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_role');
  }

  Future<void> saveToken(String token, {String? role}) async {
    try {
      await _secureStorage.write(key: 'auth_token', value: token);
      if (role != null) {
        await _secureStorage.write(key: 'user_role', value: role);
      }
    } catch (_) {
      // Ignore and continue to the fallback storage.
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    if (role != null) {
      await prefs.setString('user_role', role);
    }
  }

  Future<void> clearToken() async {
    try {
      await _secureStorage.delete(key: 'auth_token');
      await _secureStorage.delete(key: 'user_role');
    } catch (_) {
      // Ignore and continue clearing the fallback storage.
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_role');
    await prefs.setBool('is_logged_in', false);
  }

  Future<Map<String, dynamic>> get(String path, {String? token}) async {
    final response = await http.get(
      Uri.parse(ApiConfig.withBase(path)),
      headers: await _headers(token: token),
    );

    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> post(String path, {Object? body, String? token}) async {
    final response = await http.post(
      Uri.parse(ApiConfig.withBase(path)),
      headers: await _headers(token: token),
      body: body == null ? null : jsonEncode(body),
    );

    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> put(String path, {Object? body, String? token}) async {
    final response = await http.put(
      Uri.parse(ApiConfig.withBase(path)),
      headers: await _headers(token: token),
      body: body == null ? null : jsonEncode(body),
    );

    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> delete(String path, {String? token}) async {
    final response = await http.delete(
      Uri.parse(ApiConfig.withBase(path)),
      headers: await _headers(token: token),
    );

    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> _decodeResponse(http.Response response) async {
    final body = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    if (response.statusCode == 401) {
      await AuthSession.expire(clearToken: clearToken);
    }

    final message = body['message']?.toString() ?? 'Request failed';
    throw ApiException(message, response.statusCode, body);
  }
}

class ApiException implements Exception {
  ApiException(this.message, this.statusCode, this.data);

  final String message;
  final int statusCode;
  final Map<String, dynamic> data;

  @override
  String toString() => 'ApiException($statusCode): $message';
}