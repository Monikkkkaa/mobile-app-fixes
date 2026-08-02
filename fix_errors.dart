import 'dart:io';

void main() {
  final dir = Directory('lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();

  final errorHandlerCode = '''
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
    return e.toString().replaceFirst(RegExp(r'^Exception: '), '').replaceFirst(RegExp(r'^ApiException\\\(\d+\\\): '), '').trim();
  }
}
''';

  File('lib/core/utils/error_handler.dart').createSync(recursive: true);
  File('lib/core/utils/error_handler.dart').writeAsStringSync(errorHandlerCode);

  int modifiedCount = 0;

  for (final file in files) {
    if (file.path.contains('error_handler.dart')) continue;
    String content = file.readAsStringSync();
    String originalContent = content;
    
    // Pattern to replace e.toString() or e.toString().replaceFirst(...)
    if (content.contains('e.toString()')) {
      content = content.replaceAll(RegExp(r"e\.toString\(\)\.replaceFirst\(RegExp\(r'ApiException\\\(\\d\+\\\): '\), ''\)"), "ErrorHandler.getMessage(e)");
      content = content.replaceAll(RegExp(r"e\.toString\(\)\.replaceFirst\('ApiException:', 'Error:'\)\.trim\(\)"), "ErrorHandler.getMessage(e)");
      content = content.replaceAll(RegExp(r"e\.toString\(\)\.replaceFirst\('Exception: ', ''\)"), "ErrorHandler.getMessage(e)");
      content = content.replaceAll(RegExp(r"e\.toString\(\)\.replaceFirst\('Exception:', ''\)\.trim\(\)"), "ErrorHandler.getMessage(e)");
      
      content = content.replaceAll("error: e.toString()", "error: ErrorHandler.getMessage(e)");
      content = content.replaceAll("errorMsg = e.toString()", "errorMsg = ErrorHandler.getMessage(e)");
      content = content.replaceAll("errorMsg ??= e.toString()", "errorMsg ??= ErrorHandler.getMessage(e)");
      content = content.replaceAll("_error = e.toString()", "_error = ErrorHandler.getMessage(e)");
      content = content.replaceAll("\${e.toString()}", "\${ErrorHandler.getMessage(e)}");
      
      if (content != originalContent) {
        final parts = file.path.split('/');
        final depth = parts.length - 2; // e.g., lib/a.dart -> parts 2 -> depth 0. lib/a/b.dart -> parts 3 -> depth 1
        String prefix = '';
        for (int i = 0; i < depth; i++) {
          prefix += '../';
        }
        final importStr = "import '${prefix}core/utils/error_handler.dart';";
        
        if (!content.contains(importStr) && !content.contains('core/utils/error_handler.dart')) {
          final lines = content.split('\n');
          int lastImportIdx = -1;
          for (int i = 0; i < lines.length; i++) {
            if (lines[i].startsWith('import ')) lastImportIdx = i;
          }
          if (lastImportIdx != -1) {
            lines.insert(lastImportIdx + 1, importStr);
            content = lines.join('\n');
          } else {
            content = "$importStr\n$content";
          }
        }
        file.writeAsStringSync(content);
        modifiedCount++;
        print('Modified: ${file.path}');
      }
    }
  }
  print('Total files modified: $modifiedCount');
}
