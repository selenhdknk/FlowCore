import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/task_model.dart';

abstract class TaskRepository {
  Stream<List<TaskModel>> getTasksStream();
  Future<List<TaskModel>> getTasks();
  Future<void> addTask(TaskModel task);
  Future<void> updateTask(TaskModel task);
  Future<void> deleteTask(String id);
  Stream<List<TaskModel>> getTasksForProjectStream(String projectId);
}

class FirestoreTaskRepository implements TaskRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _currentUserId {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Kullanıcı oturumu bulunamadı.');
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('tasks');

  @override
  Stream<List<TaskModel>> getTasksStream() {
    try {
      return _collection
          .where('userId', isEqualTo: _currentUserId)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => TaskModel.fromMap(doc.data(), doc.id))
            .toList();
      });
    } catch (e) {
      throw Exception('Görev listesi izlenirken hata oluştu: $e');
    }
  }

  @override
  Future<List<TaskModel>> getTasks() async {
    try {
      final snapshot = await _collection
          .where('userId', isEqualTo: _currentUserId)
          .get();
      return snapshot.docs
          .map((doc) => TaskModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Görevler yüklenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> addTask(TaskModel task) async {
    try {
      final data = task.toMap();
      data['userId'] = _currentUserId;
      await _collection.add(data);
    } catch (e) {
      throw Exception('Görev eklenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> updateTask(TaskModel task) async {
    try {
      final data = task.toMap();
      data['userId'] = _currentUserId;
      await _collection.doc(task.id).update(data);
    } catch (e) {
      throw Exception('Görev güncellenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> deleteTask(String id) async {
    try {
      await _collection.doc(id).delete();
    } catch (e) {
      throw Exception('Görev silinirken hata oluştu: $e');
    }
  }

  @override
  Stream<List<TaskModel>> getTasksForProjectStream(String projectId) {
    try {
      return _collection
          .where('userId', isEqualTo: _currentUserId)
          .where('projectId', isEqualTo: projectId)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => TaskModel.fromMap(doc.data(), doc.id))
            .toList();
      });
    } catch (e) {
      throw Exception('Projeye ait görevler izlenirken hata oluştu: $e');
    }
  }
}
