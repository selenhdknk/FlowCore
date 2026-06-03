import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../repositories/providers.dart';
import '../../../../models/user_model.dart';

class AuthState {
  final bool isLoading;
  final String? errorMessage;
  final UserModel? userModel;
  final bool rememberMe;

  AuthState({
    this.isLoading = false,
    this.errorMessage,
    this.userModel,
    this.rememberMe = false,
  });

  AuthState copyWith({
    bool? isLoading,
    String? errorMessage,
    UserModel? userModel,
    bool? rememberMe,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // We pass null to clear it
      userModel: userModel ?? this.userModel,
      rememberMe: rememberMe ?? this.rememberMe,
    );
  }
}

class AuthViewModel extends StateNotifier<AuthState> {
  final Ref ref;

  AuthViewModel(this.ref) : super(AuthState()) {
    _loadRememberMe();
  }

  Future<void> _loadRememberMe() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final remember = prefs.getBool('remember_me') ?? false;
      state = state.copyWith(rememberMe: remember);
    } catch (_) {}
  }

  void toggleRememberMe(bool value) async {
    state = state.copyWith(rememberMe: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('remember_me', value);
    } catch (_) {}
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.login(email, password);
      
      if (state.rememberMe) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_email', email);
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('saved_email');
      }

      state = state.copyWith(isLoading: false, userModel: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString().replaceAll('Exception: ', ''));
      return false;
    }
  }

  Future<bool> register(String name, String email, String phone, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.register(name, email, phone, password);
      state = state.copyWith(isLoading: false, userModel: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString().replaceAll('Exception: ', ''));
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.sendPasswordResetEmail(email);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString().replaceAll('Exception: ', ''));
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.logout();
      state = AuthState(); // reset details
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> refreshProfile() async {
    final repo = ref.read(authRepositoryProvider);
    final currentFirebaseUser = repo.currentUser;
    if (currentFirebaseUser != null) {
      try {
        final details = await repo.getUserDetails(currentFirebaseUser.uid);
        if (details != null) {
          state = state.copyWith(userModel: details);
        }
      } catch (_) {}
    }
  }

  Future<void> updateProfile(UserModel user) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.updateProfile(user);
      state = state.copyWith(isLoading: false, userModel: user);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString().replaceAll('Exception: ', ''));
    }
  }
}

final authViewModelProvider = StateNotifierProvider<AuthViewModel, AuthState>((ref) {
  return AuthViewModel(ref);
});

// A quick provider to get the saved email for "Remember Me"
final savedEmailProvider = FutureProvider<String>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('saved_email') ?? '';
});
