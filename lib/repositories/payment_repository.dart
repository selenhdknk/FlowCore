import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/payment_model.dart';

abstract class PaymentRepository {
  Stream<List<PaymentModel>> getPaymentsStream();
  Future<List<PaymentModel>> getPayments();
  Future<void> addPayment(PaymentModel payment);
  Future<void> updatePayment(PaymentModel payment);
  Future<void> deletePayment(String id);
  Stream<List<PaymentModel>> getPaymentsForProjectStream(String projectId);
}

class FirestorePaymentRepository implements PaymentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _currentUserId {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Kullanıcı oturumu bulunamadı.');
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('payments');

  @override
  Stream<List<PaymentModel>> getPaymentsStream() {
    try {
      return _collection
          .where('userId', isEqualTo: _currentUserId)
          .orderBy('dueDate', descending: false)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => PaymentModel.fromMap(doc.data(), doc.id))
            .toList();
      });
    } catch (e) {
      throw Exception('Ödeme listesi izlenirken hata oluştu: $e');
    }
  }

  @override
  Future<List<PaymentModel>> getPayments() async {
    try {
      final snapshot = await _collection
          .where('userId', isEqualTo: _currentUserId)
          .orderBy('dueDate', descending: false)
          .get();
      return snapshot.docs
          .map((doc) => PaymentModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Ödemeler yüklenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> addPayment(PaymentModel payment) async {
    try {
      final data = payment.toMap();
      data['userId'] = _currentUserId;
      await _collection.add(data);
    } catch (e) {
      throw Exception('Ödeme eklenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> updatePayment(PaymentModel payment) async {
    try {
      final data = payment.toMap();
      data['userId'] = _currentUserId;
      await _collection.doc(payment.id).update(data);
    } catch (e) {
      throw Exception('Ödeme güncellenirken hata oluştu: $e');
    }
  }

  @override
  Future<void> deletePayment(String id) async {
    try {
      await _collection.doc(id).delete();
    } catch (e) {
      throw Exception('Ödeme silinirken hata oluştu: $e');
    }
  }

  @override
  Stream<List<PaymentModel>> getPaymentsForProjectStream(String projectId) {
    try {
      return _collection
          .where('userId', isEqualTo: _currentUserId)
          .where('projectId', isEqualTo: projectId)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => PaymentModel.fromMap(doc.data(), doc.id))
            .toList();
      });
    } catch (e) {
      throw Exception('Projeye ait ödemeler izlenirken hata oluştu: $e');
    }
  }
}
