import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/book_cubit.dart';
import '../cubits/review_cubit.dart';
import '../models/review.dart';
import '../navigation/app_routes.dart';
import 'book_form_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthCubit>().state is AuthAuthenticated;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => context.read<BookCubit>().loadBooks(),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 100.0,
              floating: true,
              title: const Text('IKAPI BookStore', style: TextStyle(fontWeight: FontWeight.bold)),
              actions: [
                if (isLoggedIn)
                  IconButton(
                    tooltip: 'Tambah Buku',
                    icon: const Icon(Icons.add_box_rounded),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BookFormPage()),
                    ),
                  ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Katalog Buku IKAPI 🔥', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 220,
                      child: BlocBuilder<BookCubit, BookState>(
                        builder: (context, state) {
                          if (state is BookLoading) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (state is BookError) {
                            return Center(child: Text(state.message));
                          }
                          if (state is BookLoaded) {
                            if (state.books.isEmpty) {
                              return const Center(child: Text('Belum ada buku di server.'));
                            }
                            return ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: state.books.length,
                              itemBuilder: (context, index) {
                                final book = state.books[index];
                                return GestureDetector(
                                  onTap: () => Navigator.pushNamed(context, AppRoutes.bookDetail, arguments: book),
                                  child: Container(
                                    width: 130,
                                    margin: const EdgeInsets.only(right: 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: book.hasNetworkCover
                                              ? Image.network(
                                                  book.image,
                                                  height: 150,
                                                  width: 130,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) => _fallbackImg(),
                                                )
                                              : _fallbackImg(),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Text(book.category, maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Ulasan Pembaca Terbaru 💬', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    BlocBuilder<ReviewCubit, List<Review>>(
                      builder: (context, reviews) {
                        if (reviews.isEmpty) return const Text('Belum ada ulasan.');
                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: reviews.length,
                          itemBuilder: (context, index) {
                            final rev = reviews[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                title: Text('${rev.bookTitle} (${rev.rating}⭐)'),
                                subtitle: Text('"${rev.reviewText}" - ${rev.reviewerName}'),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addReview),
        backgroundColor: const Color(0xFF6C5CE7),
        icon: const Icon(Icons.rate_review, color: Colors.white),
        label: const Text('Tulis Ulasan', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _fallbackImg() {
    return Container(
      height: 150,
      width: 130,
      color: Colors.grey.shade200,
      child: const Icon(Icons.book, size: 48, color: Colors.grey),
    );
  }
}