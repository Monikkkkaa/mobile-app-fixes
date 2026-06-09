import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  AppConfig._();

  // Toggle this to true to skip all API calls and walk through screens freely.
  // Set to false when you want to test against the real backend.
  static const bool mockMode = true;

  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? '';
}
