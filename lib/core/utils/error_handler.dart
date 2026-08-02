import 'package:dio/dio.dart';

class ErrorHandler {
  static String getMessage(Object e) {
    if (e is DioException) {
      if (e.response?.data is Map<String, dynamic>) {
        final data = e.response!.data as Map<String, dynamic>;
        if (data.containsKey('message')) return data['message'].toString();
        if (data.containsKey('error')) return data['error'].toString();
      }
      switch (e.response?.statusCode) {
        case 401: return 'Unauthorized session. Please login again.';
        case 403: return 'You do not have permission to perform this action.';
        case 404: return 'The requested resource was not found.';
        case 500: return 'A server error occurred. Please try again later.';
        case 502:
        case 503:
        case 504: return 'The server is temporarily down for maintenance.';
      }
      if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
        return 'Connection timed out. Please check your internet connection.';
      }
      if (e.type == DioExceptionType.connectionError) {
        return 'Unable to connect to the server.';
      }
      return e.message ?? 'An unexpected network error occurred.';
    }
    return e.toString().replaceFirst(RegExp(r'^Exception: '), '').replaceFirst(RegExp(r'^ApiException\(d+\): '), '').trim();
  }
}
