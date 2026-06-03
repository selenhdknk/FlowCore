import 'package:cloud_firestore/cloud_firestore.dart';

class ClientModel {
  final String id;
  final String name;
  final String companyName;
  final String email;
  final String phone;
  final String notes;
  final DateTime createdAt;

  ClientModel({
    required this.id,
    required this.name,
    required this.companyName,
    required this.email,
    required this.phone,
    required this.notes,
    required this.createdAt,
  });

  ClientModel copyWith({
    String? id,
    String? name,
    String? companyName,
    String? email,
    String? phone,
    String? notes,
    DateTime? createdAt,
  }) {
    return ClientModel(
      id: id ?? this.id,
      name: name ?? this.name,
      companyName: companyName ?? this.companyName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'companyName': companyName,
      'email': email,
      'phone': phone,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ClientModel.fromMap(Map<String, dynamic> map, String docId) {
    return ClientModel(
      id: docId,
      name: map['name'] ?? '',
      companyName: map['companyName'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      notes: map['notes'] ?? '',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
