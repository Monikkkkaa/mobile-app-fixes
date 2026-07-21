import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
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

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body,
      {String? token}) async {
    final res = await _client.patch(
      _uri(path),
      headers: _headers(token: token),
      body: jsonEncode(body),
    );
    return _parse(res);
  }

  String _errorMessage(Map<String, dynamic> data, String fallback) {
    final message = data['message'];
    if (message != null && message.toString().isNotEmpty) {
      return message.toString();
    }
    final detail = data['detail'];
    if (detail != null && detail.toString().isNotEmpty) {
      return detail.toString();
    }
    final error = data['error'];
    if (error is Map) {
      final nested = error['message'] ?? error['code'];
      if (nested != null && nested.toString().isNotEmpty) {
        return nested.toString();
      }
    } else if (error != null && error.toString().isNotEmpty) {
      return error.toString();
    }
    return fallback;
  }

MediaType? _resolveMediaType(String name) {
  final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
  switch (ext) {
    case 'pdf':
      return MediaType('application', 'pdf');
    case 'png':
      return MediaType('image', 'png');
    case 'jpg':
    case 'jpeg':
      return MediaType('image', 'jpeg');
    case 'webp':
      return MediaType('image', 'webp');
    case 'mp4':
      return MediaType('video', 'mp4');
    case 'webm':
      return MediaType('video', 'webm');
    case 'mov':
      return MediaType('video', 'quicktime');
    default:
      return null;
  }
}

  Future<Map<String, dynamic>> uploadFile({
    String? filePath,
    List<int>? fileBytes,
    String? fileName,
    required String type,
    String? token,
    Map<String, String> metadata = const {},
  }) async {
    final request = http.MultipartRequest('POST', _uri('/api/v1/upload'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.fields['type'] = type;
    request.fields.addAll(metadata);

    final name = fileName ??
        (filePath != null && filePath.contains('/')
            ? filePath.split('/').last
            : 'upload.pdf');
    final mediaType = _resolveMediaType(name);

    if (fileBytes != null && fileBytes.isNotEmpty) {
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: name,
        contentType: mediaType,
      ));
    } else if (filePath != null && filePath.isNotEmpty) {
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        filePath,
        contentType: mediaType,
      ));
    } else {
      throw const ApiException(400, 'No file data or path provided for upload');
    }

    final res = await _client.send(request);
    final body = await res.stream.bytesToString();
    return _parseBody(res.statusCode, body);
  }

  Map<String, dynamic> _parse(http.Response res) {
    return _parseBody(res.statusCode, res.body);
  }

  Map<String, dynamic> _parseBody(int statusCode, String body) {
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      if (statusCode >= 200 && statusCode < 300) return data;
      throw ApiException(
        statusCode,
        _errorMessage(data, body),
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(statusCode, 'HTTP $statusCode: $body');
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
