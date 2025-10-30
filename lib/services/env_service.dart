import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvService {
  static Future<void> init() async {
    await dotenv.load(fileName: '.env');
  }

  static String get newsApiKey => dotenv.env['NEWS_API_KEY'] ?? '';

  static String get newsApiBaseUrl => dotenv.env['NEWS_API_BASE_URL'] ?? 'https://newsapi.org/v2';

  static String get appName => dotenv.env['APP_NAME'] ?? 'AI News Hub';

  static String get appVersion => dotenv.env['APP_VERSION'] ?? '1.0.0';

  static bool get isProduction => dotenv.env['ENVIRONMENT'] == 'production';
}