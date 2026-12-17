import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/book.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

abstract class BookState {}

class BookLoading extends BookState {}

class BookLoaded extends BookState {
  final List<Book> books;
  final bool isOffline;
  final DateTime? lastSync;

  BookLoaded(
    this.books, {
    this.isOffline = false,
    this.lastSync,
  });
}

class BookError extends BookState {
  final String message;
  BookError(this.message);
}

class BookCubit extends Cubit<BookState> {
  final ApiService _api = ApiService();
  final LocalDb _db = LocalDb.instance;

  BookCubit() : super(BookLoading());

  Future<void> loadBooks() async {
    // 1. Tampilkan cache SQLite terlebih dahulu
    final cached = await _db.getBooks();
    final lastSync = await _db.getLastSync();
    if (cached.isNotEmpty) {
      emit(BookLoaded(cached, isOffline: false, lastSync: lastSync));
    } else {
      emit(BookLoading());
    }

    // 2. Sinkronkan dengan REST API Laravel
    try {
      final data = await _api.fetchBooks();
      final now = DateTime.now();
      await _db.replaceBooks(data);
      await _db.saveLastSync(now);
      emit(BookLoaded(data, isOffline: false, lastSync: now));
    } catch (e) {
      if (cached.isNotEmpty) {
        emit(BookLoaded(cached, isOffline: true, lastSync: lastSync));
      } else {
        emit(BookError(e.toString().replaceFirst('Exception: ', '')));
      }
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