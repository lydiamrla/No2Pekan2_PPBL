import '../config/api_config.dart';

class Book {
  final String id;
  final int userId;
  final int categoryId;
  final String title;
  final String author;
  final String penerbit;
  final double price;
  final int stok;
  final String category;
  final String description;
  final String image;
  final String? uploaderName;

  Book({
    required this.id,
    this.userId = 0,
    this.categoryId = 0,
    required this.title,
    required this.author,
    this.penerbit = 'Anggota IKAPI Jabar',
    required this.price,
    this.stok = 0,
    required this.category,
    this.description = '',
    required this.image,
    this.uploaderName,
  });

  bool get hasNetworkCover => image.startsWith('http');

  factory Book.fromJson(Map<String, dynamic> json) {
    final baseHost = ApiConfig.baseUrl.replaceAll('/api', '');
    String rawCover = json['cover_url'] ?? '';
    if (rawCover.isNotEmpty) {
      rawCover = rawCover
          .replaceFirst('http://127.0.0.1:8000', baseHost)
          .replaceFirst('http://localhost:8000', baseHost);
    }

    final catName = json['category'] != null
        ? (json['category']['nama_kategori'] ?? 'Umum')
        : 'Umum';
    final penerbit = json['penerbit'] ?? 'Anggota IKAPI';
    final stok = int.tryParse(json['stok'].toString()) ?? 0;

    return Book(
      id: json['id'].toString(),
      userId: int.tryParse(json['user_id'].toString()) ?? 0,
      categoryId: int.tryParse(json['category_id'].toString()) ?? 0,
      title: json['judul'] ?? '',
      author: json['penulis'] ?? '',
      penerbit: penerbit,
      price: double.tryParse(json['harga'].toString()) ?? 0,
      stok: stok,
      category: catName,
      description: 'Penerbit: $penerbit • Kategori: $catName • Stok tersedia: $stok eksemplar.',
      image: rawCover,
      uploaderName: json['user'] != null ? json['user']['name'] : null,
    );
  }
}

// Tetap disediakan sebagai fallback jika dibutuhkan file lain
final List<Book> dummyBooks = [];