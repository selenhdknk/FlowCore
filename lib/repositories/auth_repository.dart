import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Stream<User?> get authStateChanges;
  User? get currentUser;
  Future<UserModel?> getUserDetails(String uid);
  Future<UserModel> login(String email, String password);
  Future<UserModel> register(String name, String email, String phone, String password);
  Future<void> logout();
  Future<void> sendPasswordResetEmail(String email);
  Future<void> updateProfile(UserModel user);
}

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Future<UserModel?> getUserDetails(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      throw Exception('Kullanıcı bilgileri alınamadı: $e');
    }
  }

  @override
  Future<UserModel> login(String email, String password) async {
    try {
      final credentials = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      
      if (credentials.user == null) {
        throw Exception('Giriş başarısız oldu.');
      }
      
      final details = await getUserDetails(credentials.user!.uid);
      if (details != null) {
        return details;
      }
      
      // Fallback if record doesn't exist in firestore
      return UserModel(
        uid: credentials.user!.uid,
        name: credentials.user!.displayName ?? 'Kullanıcı',
        email: credentials.user!.email ?? email,
        phone: '',
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Giriş yaparken bir hata oluştu: $e');
    }
  }

  @override
  Future<UserModel> register(String name, String email, String phone, String password) async {
    try {
      final credentials = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (credentials.user == null) {
        throw Exception('Kayıt başarısız oldu.');
      }

      final newUser = UserModel(
        uid: credentials.user!.uid,
        name: name,
        email: email.trim(),
        phone: phone,
      );

      await _firestore.collection('users').doc(newUser.uid).set(newUser.toMap());
      await credentials.user!.updateDisplayName(name);

      return newUser;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Kayıt olurken bir hata oluştu: $e');
    }
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Şifre sıfırlama e-postası gönderilemedi: $e');
    }
  }

  @override
  Future<void> updateProfile(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.uid).update(user.toMap());
      if (_auth.currentUser != null) {
        await _auth.currentUser!.updateDisplayName(user.name);
      }
    } catch (e) {
      throw Exception('Profil güncellenirken hata oluştu: $e');
    }
  }

  Exception _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return Exception('Bu e-posta adresiyle kayıtlı bir kullanıcı bulunamadı.');
      case 'wrong-password':
        return Exception('Geçersiz şifre girdiniz.');
      case 'email-already-in-use':
        return Exception('Bu e-posta adresi zaten kullanımda.');
      case 'invalid-email':
        return Exception('Lütfen geçerli bir e-posta adresi yazın.');
      case 'weak-password':
        return Exception('Şifre çok zayıf. Lütfen daha güçlü bir şifre seçin.');
      case 'network-request-failed':
        return Exception('Ağ hatası. Lütfen internet bağlantınızı kontrol edin.');
      case 'user-disabled':
        return Exception('Bu hesap devre dışı bırakılmış.');
      default:
        return Exception(e.message ?? 'Bir kimlik doğrulama hatası oluştu.');
    }
  }
}
