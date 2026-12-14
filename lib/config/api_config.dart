class ApiConfig {
  static const String baseUrl = 'http://172.25.144.1:8000/api';

  static const String register = '$baseUrl/auth/register';
  static const String login = '$baseUrl/auth/login';
  static const String me = '$baseUrl/auth/me';
  static const String logout = '$baseUrl/auth/logout';

  static const String categories = '$baseUrl/categories';
  static String categoryDetail(int id) => '$baseUrl/categories/$id';

  static const String books = '$baseUrl/books';
  static String bookDetail(int id) => '$baseUrl/books/$id';
  static String bookCover(int id) => '$baseUrl/books/$id/cover';
}