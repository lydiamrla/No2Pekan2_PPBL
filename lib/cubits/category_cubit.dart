import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/category.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

abstract class CategoryState {}

class CategoryLoading extends CategoryState {}

class CategoryLoaded extends CategoryState {
  final List<Category> categories;
  final bool isOffline;

  CategoryLoaded(this.categories, {this.isOffline = false});
}

class CategoryError extends CategoryState {
  final String message;
  CategoryError(this.message);
}

class CategoryCubit extends Cubit<CategoryState> {
  final ApiService _api = ApiService();
  final LocalDb _db = LocalDb.instance;

  CategoryCubit() : super(CategoryLoading());

  Future<void> loadCategories() async {
    // 1. Tampilkan cache SQLite terlebih dahulu
    final cached = await _db.getCategories();
    if (cached.isNotEmpty) {
      emit(CategoryLoaded(cached, isOffline: false));
    } else {
      emit(CategoryLoading());
    }

    // 2. Sinkronkan dengan REST API Laravel
    try {
      final data = await _api.fetchCategories();
      await _db.replaceCategories(data);
      emit(CategoryLoaded(data, isOffline: false));
    } catch (e) {
      if (cached.isNotEmpty) {
        emit(CategoryLoaded(cached, isOffline: true));
      } else {
        emit(CategoryError(e.toString().replaceFirst('Exception: ', '')));
      }
    }
  }

  Future<String?> addCategory(String nama, String? deskripsi) async {
    try {
      await _api.createCategory(nama, deskripsi);
      await loadCategories();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> editCategory(int id, String nama, String? deskripsi) async {
    try {
      await _api.updateCategory(id, nama, deskripsi);
      await loadCategories();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> removeCategory(int id) async {
    try {
      await _api.deleteCategory(id);
      await loadCategories();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }
}