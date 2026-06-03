import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../repositories/providers.dart';

abstract class StorageService {
  Future<String> uploadProfilePicture(String userId, File file);
}

class FirebaseStorageService implements StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  @override
  Future<String> uploadProfilePicture(String userId, File file) async {
    try {
      final ref = _storage.ref().child('profile_pictures').child('$userId.jpg');
      final uploadTask = await ref.putFile(file);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Profil resmi yüklenirken hata oluştu: $e');
    }
  }
}

class MockStorageService implements StorageService {
  @override
  Future<String> uploadProfilePicture(String userId, File file) async {
    await Future.delayed(const Duration(seconds: 1));
    // Return a dummy placeholder image URL
    return 'https://api.dicebear.com/7.x/adventurer/svg?seed=$userId';
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  final useFirebase = false;
  return useFirebase ? FirebaseStorageService() : MockStorageService();
});
