import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/category.dart';
import '../services/api_service.dart';

abstract class CategoryState {}
class CategoryLoading extends CategoryState {}
class CategoryLoaded extends CategoryState {
  final List<Category> categories;
  CategoryLoaded(this.categories);
}
class CategoryError extends CategoryState {
  final String message;
  CategoryError(this.message);
}

class CategoryCubit extends Cubit<CategoryState> {
  final ApiService _api = ApiService();
  CategoryCubit() : super(CategoryLoading());

  Future<void> loadCategories() async {
    emit(CategoryLoading());
    try {
      final data = await _api.fetchCategories();
      emit(CategoryLoaded(data));
    } catch (e) {
      emit(CategoryError(e.toString().replaceFirst('Exception: ', '')));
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