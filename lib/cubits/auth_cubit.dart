import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

abstract class AuthState {}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final int id;
  final String name;
  final String email;
  AuthAuthenticated({required this.id, required this.name, required this.email});
}

class AuthUnauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}

class AuthCubit extends Cubit<AuthState> {
  final ApiService _api = ApiService();
  final LocalDb _db = LocalDb.instance;

  AuthCubit() : super(AuthInitial());

  Future<void> checkSession() async {
    final token = await _api.getToken();
    if (token == null) {
      emit(AuthUnauthenticated());
      return;
    }

    final savedUser = await _db.getSessionUser();
    try {
      final u = await _api.getMe();
      await _db.updateSessionUser(u);
      emit(AuthAuthenticated(
        id: int.tryParse(u['id'].toString()) ?? 0,
        name: u['name'] ?? '',
        email: u['email'] ?? '',
      ));
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('unauthenticated') || msg.contains('401')) {
        await _api.clearToken();
        emit(AuthUnauthenticated());
      } else if (savedUser != null) {
        // Offline / server mati: tetap login pakai data dari SQLite
        emit(AuthAuthenticated(
          id: int.tryParse(savedUser['id'].toString()) ?? 0,
          name: (savedUser['name'] ?? '').toString(),
          email: (savedUser['email'] ?? '').toString(),
        ));
      } else {
        emit(AuthUnauthenticated());
      }
    }
  }

  Future<void> login(String email, String password) async {
    emit(AuthLoading());
    try {
      final u = await _api.login(email, password);
      emit(AuthAuthenticated(
        id: int.tryParse(u['id'].toString()) ?? 0,
        name: u['name'] ?? '',
        email: u['email'] ?? '',
      ));
    } catch (e) {
      emit(AuthError(e.toString().replaceFirst('Exception: ', '')));
      emit(AuthUnauthenticated());
    }
  }

  Future<void> register(
      String name, String email, String password, String confirm) async {
    emit(AuthLoading());
    try {
      final u = await _api.register(name, email, password, confirm);
      emit(AuthAuthenticated(
        id: int.tryParse(u['id'].toString()) ?? 0,
        name: u['name'] ?? '',
        email: u['email'] ?? '',
      ));
    } catch (e) {
      emit(AuthError(e.toString().replaceFirst('Exception: ', '')));
      emit(AuthUnauthenticated());
    }
  }

  Future<void> logout() async {
    emit(AuthLoading());
    await _api.logout();
    emit(AuthUnauthenticated());
  }
}