import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentModel {
  final String id;
  final String clientId;
  final String clientName;
  final String projectId;
  final String projectName;
  final double amount;
  final DateTime dueDate;
  final DateTime? paymentDate;
  final String status; // 'Paid', 'Pending', 'Overdue'

  PaymentModel({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.projectId,
    required this.projectName,
    required this.amount,
    required this.dueDate,
    this.paymentDate,
    required this.status,
  });

  PaymentModel copyWith({
    String? id,
    String? clientId,
    String? clientName,
    String? projectId,
    String? projectName,
    double? amount,
    DateTime? dueDate,
    DateTime? paymentDate,
    String? status,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      projectId: projectId ?? this.projectId,
      projectName: projectName ?? this.projectName,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      paymentDate: paymentDate ?? this.paymentDate,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'clientId': clientId,
      'clientName': clientName,
      'projectId': projectId,
      'projectName': projectName,
      'amount': amount,
      'dueDate': Timestamp.fromDate(dueDate),
      'paymentDate': paymentDate != null ? Timestamp.fromDate(paymentDate!) : null,
      'status': status,
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map, String docId) {
    return PaymentModel(
      id: docId,
      clientId: map['clientId'] ?? '',
      clientName: map['clientName'] ?? '',
      projectId: map['projectId'] ?? '',
      projectName: map['projectName'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      dueDate: map['dueDate'] != null
          ? (map['dueDate'] as Timestamp).toDate()
          : DateTime.now(),
      paymentDate: map['paymentDate'] != null
          ? (map['paymentDate'] as Timestamp).toDate()
          : null,
      status: map['status'] ?? 'Pending',
    );
  }
}
