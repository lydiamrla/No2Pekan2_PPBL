import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/book.dart';
import '../models/category.dart';

typedef JsonMap = Map<String, dynamic>;

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();
  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'ikapi_local.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // 1. Sesi login (1 baris, id = 1)
        await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY,
            token TEXT NOT NULL,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            login_at TEXT NOT NULL
          )
        ''');

        // 2. Pengaturan key-value (theme_mode, last_sync)
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        // 3. Cache kategori
        await db.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY,
            nama_kategori TEXT NOT NULL,
            deskripsi TEXT,
            synced_at TEXT NOT NULL
          )
        ''');

        // 4. Cache buku
        await db.execute('''
          CREATE TABLE books (
            id TEXT PRIMARY KEY,
            user_id INTEGER,
            category_id INTEGER,
            title TEXT NOT NULL,
            author TEXT NOT NULL,
            penerbit TEXT NOT NULL,
            price REAL NOT NULL,
            stok INTEGER NOT NULL,
            category TEXT NOT NULL,
            image TEXT,
            synced_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ===== 1. SESSION (TOKEN + USER) =====
  Future<void> saveSession(String token, JsonMap user) async {
    final db = await database;
    await db.insert(
      'session',
      {
        'id': 1,
        'token': token,
        'user_id': int.tryParse(user['id'].toString()) ?? 0,
        'name': user['name'] ?? '',
        'email': user['email'] ?? '',
        'login_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getToken() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    return rows.isEmpty ? null : rows.first['token'] as String;
  }

  Future<JsonMap?> getSessionUser() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    if (rows.isEmpty) return null;
    final row = rows.first;
    return {
      'id': row['user_id'],
      'name': row['name'],
      'email': row['email'],
    };
  }

  Future<void> updateSessionUser(JsonMap user) async {
    final db = await database;
    await db.update(
      'session',
      {
        'user_id': int.tryParse(user['id'].toString()) ?? 0,
        'name': user['name'] ?? '',
        'email': user['email'] ?? '',
      },
      where: 'id = 1',
    );
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete('session');
  }

  // ===== 2. SETTINGS (THEME & LAST SYNC) =====
  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DateTime?> getLastSync() async {
    final value = await getSetting('last_sync');
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> saveLastSync(DateTime time) =>
      saveSetting('last_sync', time.toIso8601String());

  // ===== 3. CACHE CATEGORIES =====
  Future<void> replaceCategories(List<Category> list) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete('categories');
      final batch = txn.batch();
      for (final item in list) {
        batch.insert('categories', {
          'id': item.id,
          'nama_kategori': item.namaKategori,
          'deskripsi': item.deskripsi,
          'synced_at': now,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Category>> getCategories() async {
    final db = await database;
    final rows = await db.query('categories', orderBy: 'id DESC');
    return rows.map((r) => Category.fromJson(r)).toList();
  }

  // ===== 4. CACHE BOOKS =====
  Future<void> replaceBooks(List<Book> list) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete('books');
      final batch = txn.batch();
      for (final b in list) {
        batch.insert('books', {
          'id': b.id,
          'user_id': b.userId,
          'category_id': b.categoryId,
          'title': b.title,
          'author': b.author,
          'penerbit': b.penerbit,
          'price': b.price,
          'stok': b.stok,
          'category': b.category,
          'image': b.image,
          'synced_at': now,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Book>> getBooks() async {
    final db = await database;
    final rows = await db.query('books', orderBy: 'synced_at DESC');
    return rows.map((r) {
      return Book(
        id: r['id'].toString(),
        userId: int.tryParse(r['user_id'].toString()) ?? 0,
        categoryId: int.tryParse(r['category_id'].toString()) ?? 0,
        title: (r['title'] ?? '').toString(),
        author: (r['author'] ?? '').toString(),
        penerbit: (r['penerbit'] ?? 'Anggota IKAPI').toString(),
        price: double.tryParse(r['price'].toString()) ?? 0,
        stok: int.tryParse(r['stok'].toString()) ?? 0,
        category: (r['category'] ?? 'Umum').toString(),
        image: (r['image'] ?? '').toString(),
      );
    }).toList();
  }
}