import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/book_cubit.dart';
import '../cubits/cart_cubit.dart';
import '../cubits/category_cubit.dart';
import '../cubits/favorit_cubit.dart';
import '../models/book.dart';
import '../navigation/app_routes.dart';
import 'book_form_page.dart';

class BooksPage extends StatefulWidget {
  const BooksPage({super.key});

  @override
  State<BooksPage> createState() => _BooksPageState();
}

class _BooksPageState extends State<BooksPage> {
  String _searchQuery = '';
  int? _selectedCategoryId; // null = Semua Kategori

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthCubit>().state is AuthAuthenticated;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Buku', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (isLoggedIn)
            IconButton(
              tooltip: 'Tambah Buku',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BookFormPage()),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Kolom Pencarian
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Cari judul atau penulis...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF6C5CE7)),
                filled: true,
                fillColor: Colors.purple.shade50.withOpacity(0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),

          // Filter Kategori dari API Laravel
          BlocBuilder<CategoryCubit, CategoryState>(
            builder: (context, catState) {
              if (catState is CategoryLoaded && catState.categories.isNotEmpty) {
                return SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('Semua'),
                          selected: _selectedCategoryId == null,
                          onSelected: (_) => setState(() => _selectedCategoryId = null),
                        ),
                      ),
                      ...catState.categories.map((cat) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat.namaKategori),
                              selected: _selectedCategoryId == cat.id,
                              onSelected: (_) => setState(() {
                                _selectedCategoryId =
                                    _selectedCategoryId == cat.id ? null : cat.id;
                              }),
                            ),
                          )),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          const SizedBox(height: 8),

          // Daftar Buku dari BookCubit (API Laravel)
          Expanded(
            child: BlocBuilder<BookCubit, BookState>(
              builder: (context, bookState) {
                if (bookState is BookLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (bookState is BookError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(bookState.message, textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () => context.read<BookCubit>().loadBooks(),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  );
                }
                if (bookState is BookLoaded) {
                  final filteredBooks = bookState.books.where((book) {
                    final matchQuery =
                        book.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                        book.author.toLowerCase().contains(_searchQuery.toLowerCase());
                    final matchCategory = _selectedCategoryId == null ||
                        book.categoryId == _selectedCategoryId;
                    return matchQuery && matchCategory;
                  }).toList();

                  if (filteredBooks.isEmpty) {
                    return const Center(child: Text('Buku tidak ditemukan.'));
                  }

                  return RefreshIndicator(
                    onRefresh: () => context.read<BookCubit>().loadBooks(),
                    child: BlocBuilder<FavoriteCubit, Set<String>>(
                      builder: (context, favoritSet) {
                        return BlocBuilder<CartCubit, List<Book>>(
                          builder: (context, cartItems) {
                            final cartCubit = context.read<CartCubit>();

                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: filteredBooks.length,
                              itemBuilder: (context, index) {
                                final book = filteredBooks[index];
                                final isFavorit = favoritSet.contains(book.id);
                                final isInCart = cartCubit.isBookInCart(book);

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.03),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(12),
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: book.hasNetworkCover
                                          ? Image.network(
                                              book.image,
                                              width: 50,
                                              height: 70,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => _fallbackCover(),
                                            )
                                          : _fallbackCover(),
                                    ),
                                    title: Text(book.title,
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text('${book.author} • ${book.category}'),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            isFavorit ? Icons.star : Icons.star_border,
                                            color: isFavorit ? Colors.amber : null,
                                          ),
                                          onPressed: () {
                                            context.read<FavoriteCubit>().toggleFavorite(book.id);
                                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(isFavorit
                                                    ? 'Dihapus dari favorit ⭐'
                                                    : 'Berhasil ditambahkan ke favorit ⭐'),
                                                duration: const Duration(seconds: 2),
                                              ),
                                            );
                                          },
                                        ),
                                        IconButton(
                                          icon: Icon(
                                            isInCart
                                                ? Icons.shopping_bag
                                                : Icons.add_shopping_cart,
                                            color: const Color(0xFF6C5CE7),
                                          ),
                                          onPressed: () {
                                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                            if (isInCart) {
                                              cartCubit.hapusDariKeranjang(book);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('Buku dihapus dari keranjang 🛍️'),
                                                  duration: Duration(seconds: 2),
                                                ),
                                              );
                                            } else {
                                              cartCubit.tambahKeKeranjang(book);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('Berhasil ditambahkan ke keranjang 🛍️'),
                                                  duration: Duration(seconds: 2),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    onTap: () {
                                      Navigator.pushNamed(context, AppRoutes.bookDetail,
                                          arguments: book);
                                    },
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackCover() {
    return Container(
      width: 50,
      height: 70,
      color: Colors.grey.shade200,
      child: const Icon(Icons.book, color: Colors.grey),
    );
  }
}