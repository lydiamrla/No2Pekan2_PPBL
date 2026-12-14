import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/book.dart';
import '../services/api_service.dart';

abstract class BookState {}
class BookLoading extends BookState {}
class BookLoaded extends BookState {
  final List<Book> books;
  BookLoaded(this.books);
}
class BookError extends BookState {
  final String message;
  BookError(this.message);
}

class BookCubit extends Cubit<BookState> {
  final ApiService _api = ApiService();
  BookCubit() : super(BookLoading());

  Future<void> loadBooks() async {
    emit(BookLoading());
    try {
      final data = await _api.fetchBooks();
      emit(BookLoaded(data));
    } catch (e) {
      emit(BookError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<String?> addBook({
    required int categoryId,
    required String judul,
    required String penulis,
    required String penerbit,
    required int harga,
    required int stok,
    File? coverFile,
  }) async {
    try {
      await _api.createBook(
        categoryId: categoryId,
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        harga: harga,
        stok: stok,
        coverFile: coverFile,
      );
      await loadBooks();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> editBook({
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
    try {
      await _api.updateBook(
        id: id,
        categoryId: categoryId,
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        harga: harga,
        stok: stok,
        coverFile: coverFile,
        removeCover: removeCover,
      );
      await loadBooks();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> removeBook(String id) async {
    try {
      await _api.deleteBook(id);
      await loadBooks();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }
}