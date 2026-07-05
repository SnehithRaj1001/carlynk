import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppEnv {
  static String require(String key) {
    final value = dotenv.env[key];
    if (value == null || value.isEmpty) {
      throw StateError('Missing required environment value: $key');
    }
    return value;
  }
}