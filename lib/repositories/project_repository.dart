import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/project_model.dart';

abstract class ProjectRepository {
  Stream<List<ProjectModel>> getProjectsStream();
  Future<List<ProjectModel>> getProjects();
  Future<void> addProject(ProjectModel project);
  Future<void> updateProject(ProjectModel project);
  Future<void> deleteProject(String id);
  Stream<List<ProjectModel>> getProjectsForClientStream(String clientId);
}

class FirestoreProjectRepository implements ProjectRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _currentUserId {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Kullanıcı oturumu bulunamadı.');
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('projects');

  @override
  Stream<List<ProjectModel>> getProjectsStream() {
    try {
      return _collection
          .where('userId', isEqualTo: _currentUserId)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => ProjectModel.fromMap(doc.data(), doc.id))
            .toList();
      });
    } catch (e) {
      throw Exception('Proje listesi izlenirken hata oluştu: $e');
    }
  }

  @override
  Future<List<ProjectModel>> getProjects() async {
    try {
      final snapshot = await _collection
          .where('userId', isEqualTo: _currentUserId)
          .get();
      return snapshot.docs
          .map((doc) => ProjectModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Projeler yüklenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> addProject(ProjectModel project) async {
    try {
      final data = project.toMap();
      data['userId'] = _currentUserId;
      await _collection.add(data);
    } catch (e) {
      throw Exception('Proje eklenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> updateProject(ProjectModel project) async {
    try {
      final data = project.toMap();
      data['userId'] = _currentUserId;
      await _collection.doc(project.id).update(data);
    } catch (e) {
      throw Exception('Proje güncellenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> deleteProject(String id) async {
    try {
      await _collection.doc(id).delete();
    } catch (e) {
      throw Exception('Proje silinirken hata oluştu: $e');
    }
  }

  @override
  Stream<List<ProjectModel>> getProjectsForClientStream(String clientId) {
    try {
      return _collection
          .where('userId', isEqualTo: _currentUserId)
          .where('clientId', isEqualTo: clientId)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => ProjectModel.fromMap(doc.data(), doc.id))
            .toList();
      });
    } catch (e) {
      throw Exception('Müşteriye ait projeler izlenirken hata oluştu: $e');
    }
  }
}
