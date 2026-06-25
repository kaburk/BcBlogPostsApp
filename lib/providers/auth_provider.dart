import 'package:bc_blog_posts_app/models/user_session.dart';
import 'package:bc_blog_posts_app/services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider =
    StateNotifierProvider<AuthController, AsyncValue<UserSession?>>((ref) {
      return AuthController(ref.read(authServiceProvider));
    });

class AuthController extends StateNotifier<AsyncValue<UserSession?>> {
  AuthController(this._authService) : super(const AsyncLoading()) {
    _init();
  }

  final AuthService _authService;

  Future<void> _init() async {
    final restored = await _authService.restoreSession();
    state = AsyncData(restored);
  }

  Future<void> login(String email, String password) async {
    try {
      final session = await _authService.login(email: email, password: password);
      state = AsyncData(session);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    state = const AsyncData(null);
  }
}
