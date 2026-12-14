class Category {
  final int id;
  final String namaKategori;
  final String? deskripsi;

  Category({
    required this.id,
    required this.namaKategori,
    this.deskripsi,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: int.tryParse(json['id'].toString()) ?? 0,
      namaKategori: json['nama_kategori'] ?? '',
      deskripsi: json['deskripsi'],
    );
  }
}