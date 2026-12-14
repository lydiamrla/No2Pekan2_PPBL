import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/book_cubit.dart';
import '../cubits/cart_cubit.dart';
import '../cubits/favorit_cubit.dart';
import '../models/book.dart';
import 'book_form_page.dart';

class BookDetailPage extends StatefulWidget {
  final Book book;
  const BookDetailPage({super.key, required this.book});

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage> {
  bool _sedangMemproses = false;

  void _prosesTambahKeranjang(Book book) async {
    setState(() => _sedangMemproses = true);
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    final cartCubit = context.read<CartCubit>();
    final isInCart = cartCubit.isBookInCart(book);
    isInCart ? cartCubit.hapusDariKeranjang(book) : cartCubit.tambahKeKeranjang(book);

    setState(() => _sedangMemproses = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isInCart
            ? 'Buku "${book.title}" dihapus dari keranjang 🛍️'
            : 'Buku "${book.title}" berhasil ditambahkan ke keranjang 🛍️'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final isOwner = auth is AuthAuthenticated && auth.id == widget.book.userId;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (isOwner) ...[
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => BookFormPage(book: widget.book)),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () async {
                final err = await context.read<BookCubit>().removeBook(widget.book.id);
                if (!context.mounted) return;
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err), backgroundColor: Colors.red),
                  );
                } else {
                  Navigator.pop(context);
                }
              },
            ),
          ],
          BlocBuilder<FavoriteCubit, Set<String>>(
            builder: (context, favoritSet) {
              final isFav = favoritSet.contains(widget.book.id);
              return IconButton(
                icon: Icon(isFav ? Icons.star : Icons.star_border, color: isFav ? Colors.amber : Colors.grey),
                onPressed: () => context.read<FavoriteCubit>().toggleFavorite(widget.book.id),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: widget.book.hasNetworkCover
                    ? Image.network(
                        widget.book.image,
                        height: 260,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholderCover(),
                      )
                    : _placeholderCover(),
              ),
            ),
            const SizedBox(height: 24),
            Chip(label: Text(widget.book.category)),
            const SizedBox(height: 8),
            Text(widget.book.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Oleh ${widget.book.author} • ${widget.book.penerbit}', style: const TextStyle(color: Colors.grey, fontSize: 15)),
            const SizedBox(height: 16),
            Text('Rp ${widget.book.price.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 22, color: Color(0xFF6C5CE7), fontWeight: FontWeight.bold)),
            const Divider(height: 32),
            const Text('Informasi Buku', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(widget.book.description, style: const TextStyle(height: 1.6)),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(20),
        child: BlocBuilder<CartCubit, List<Book>>(
          builder: (context, cartItems) {
            final isInCart = context.read<CartCubit>().isBookInCart(widget.book);
            return Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF0984E3), Color(0xFF6C5CE7)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ElevatedButton.icon(
                onPressed: _sedangMemproses ? null : () => _prosesTambahKeranjang(widget.book),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: Icon(isInCart ? Icons.delete_outline : Icons.shopping_cart, color: Colors.white),
                label: Text(
                  isInCart ? 'Hapus dari Keranjang' : 'Tambah ke Keranjang',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _placeholderCover() {
    return Container(
      height: 220,
      width: 160,
      color: Colors.grey.shade200,
      child: const Icon(Icons.book, size: 64, color: Colors.grey),
    );
  }
}