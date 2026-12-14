import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/book.dart';
import '../models/category.dart';

typedef JsonMap = Map<String, dynamic>;
typedef HeaderMap = Map<String, String>;

class ApiService {
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  Future<HeaderMap> _headers({bool jsonBody = true}) async {
    final token = await getToken();
    return {
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  String _extractError(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body['errors'] != null && body['errors'] is Map) {
        final errors = body['errors'] as JsonMap;
        return errors.values.first[0].toString();
      }
      return body['message'] ?? 'Error ${res.statusCode}';
    } catch (_) {
      return 'Error ${res.statusCode}';
    }
  }

  // ===== AUTH =====
  Future<JsonMap> login(String email, String password) async {
    final res = await http.post(
      Uri.parse(ApiConfig.login),
      headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final token = data['token'] ?? data['access_token'];
      if (token != null) await saveToken(token);
      return data['user'] as JsonMap;
    }
    throw Exception(_extractError(res));
  }

  Future<JsonMap> register(
      String name, String email, String password, String confirm) async {
    final res = await http.post(
      Uri.parse(ApiConfig.register),
      headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': confirm,
      }),
    );
    if (res.statusCode == 201 || res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final token = data['token'] ?? data['access_token'];
      if (token != null) await saveToken(token);
      return data['user'] as JsonMap;
    }
    throw Exception(_extractError(res));
  }

  Future<JsonMap> getMe() async {
    final res = await http.get(Uri.parse(ApiConfig.me), headers: await _headers());
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return (data['user'] ?? data) as JsonMap;
    }
    throw Exception(_extractError(res));
  }

  Future<void> logout() async {
    try {
      await http.post(Uri.parse(ApiConfig.logout), headers: await _headers());
    } finally {
      await clearToken();
    }
  }

  // ===== CATEGORIES =====
  Future<List<Category>> fetchCategories() async {
    final res = await http.get(
      Uri.parse(ApiConfig.categories),
      headers: {'Accept': 'application/json'},
    );
    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      final List list = decoded is List ? decoded : (decoded['data'] ?? []);
      return list.map((e) => Category.fromJson(e)).toList();
    }
    throw Exception(_extractError(res));
  }

  Future<void> createCategory(String nama, String? deskripsi) async {
    final res = await http.post(
      Uri.parse(ApiConfig.categories),
      headers: await _headers(),
      body: jsonEncode({'nama_kategori': nama, 'deskripsi': deskripsi}),
    );
    if (res.statusCode != 201 && res.statusCode != 200) {
      throw Exception(_extractError(res));
    }
  }

  Future<void> updateCategory(int id, String nama, String? deskripsi) async {
    final res = await http.patch(
      Uri.parse(ApiConfig.categoryDetail(id)),
      headers: await _headers(),
      body: jsonEncode({'nama_kategori': nama, 'deskripsi': deskripsi}),
    );
    if (res.statusCode != 200) throw Exception(_extractError(res));
  }

  Future<void> deleteCategory(int id) async {
    final res = await http.delete(
      Uri.parse(ApiConfig.categoryDetail(id)),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw Exception(_extractError(res));
  }

  // ===== BOOKS =====
  Future<List<Book>> fetchBooks() async {
    final res = await http.get(
      Uri.parse(ApiConfig.books),
      headers: {'Accept': 'application/json'},
    );
    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      final List list = decoded is List ? decoded : (decoded['data'] ?? []);
      return list.map((e) => Book.fromJson(e)).toList();
    }
    throw Exception(_extractError(res));
  }

  Future<void> createBook({
    required int categoryId,
    required String judul,
    required String penulis,
    required String penerbit,
    required int harga,
    required int stok,
    File? coverFile,
  }) async {
    final token = await getToken();
    final req = http.MultipartRequest('POST', Uri.parse(ApiConfig.books));
    req.headers.addAll({
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    req.fields['category_id'] = categoryId.toString();
    req.fields['judul'] = judul;
    req.fields['penulis'] = penulis;
    req.fields['penerbit'] = penerbit;
    req.fields['harga'] = harga.toString();
    req.fields['stok'] = stok.toString();

    if (coverFile != null) {
      req.files.add(await http.MultipartFile.fromPath('cover', coverFile.path));
    }

    final res = await http.Response.fromStream(await req.send());
    if (res.statusCode != 201 && res.statusCode != 200) {
      throw Exception(_extractError(res));
    }
  }

  Future<void> updateBook({
    required String id,
    required int categoryId,
    required String judul,
    required String penulis,
    required String penerbit,
    required int harga,
    required int stok,
    File? coverFile,
    bool removeCover = false,
  }) async {
    final token = await getToken();
    final req = http.MultipartRequest('POST', Uri.parse('${ApiConfig.books}/$id'));
    req.headers.addAll({
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    req.fields['_method'] = 'PATCH';
    req.fields['category_id'] = categoryId.toString();
    req.fields['judul'] = judul;
    req.fields['penulis'] = penulis;
    req.fields['penerbit'] = penerbit;
    req.fields['harga'] = harga.toString();
    req.fields['stok'] = stok.toString();
    if (removeCover) req.fields['remove_cover'] = '1';

    if (coverFile != null) {
      req.files.add(await http.MultipartFile.fromPath('cover', coverFile.path));
    }

    final res = await http.Response.fromStream(await req.send());
    if (res.statusCode != 200) throw Exception(_extractError(res));
  }

  Future<void> deleteBook(String id) async {
    final res = await http.delete(
      Uri.parse('${ApiConfig.books}/$id'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw Exception(_extractError(res));
  }
}