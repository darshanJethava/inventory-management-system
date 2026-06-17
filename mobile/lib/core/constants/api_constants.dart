import '../config/api_config.dart';

class ApiConstants {
  static String get baseUrl => ApiConfig.baseApiUrl;

  static String rest(String path) {
    assert(path.startsWith('/'), path);
    return '$baseUrl$path';
  }
}