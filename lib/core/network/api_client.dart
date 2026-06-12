import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  final _client = http.Client();

  Map<String, String> _headers({String? token}) => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path) => Uri.parse('${AppConfig.baseUrl}$path');

  Future<Map<String, dynamic>> get(String path, {String? token}) async {
    final res = await _client.get(_uri(path), headers: _headers(token: token));
    return _parse(res);
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body,
      {String? token}) async {
    final res = await _client.post(
      _uri(path),
      headers: _headers(token: token),
      body: jsonEncode(body),
    );
    return _parse(res);
  }

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body,
      {String? token}) async {
    final res = await _client.put(
      _uri(path),
      headers: _headers(token: token),
      body: jsonEncode(body),
    );
    return _parse(res);
  }

  Map<String, dynamic> _parse(http.Response res) {
    try {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 200 && res.statusCode < 300) return data;
      final msg = data['message'] ?? data['error'] ?? data['detail'] ?? res.body;
      throw ApiException(res.statusCode, msg.toString());
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(res.statusCode, 'HTTP ${res.statusCode}: ${res.body}');
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}
