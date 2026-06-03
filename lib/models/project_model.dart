import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectModel {
  final String id;
  final String name;
  final String description;
  final String clientId;
  final String clientName;
  final double budget;
  final DateTime deadline;
  final String status; // 'Active', 'Pending', 'Completed'

  ProjectModel({
    required this.id,
    required this.name,
    required this.description,
    required this.clientId,
    required this.clientName,
    required this.budget,
    required this.deadline,
    required this.status,
  });

  ProjectModel copyWith({
    String? id,
    String? name,
    String? description,
    String? clientId,
    String? clientName,
    double? budget,
    DateTime? deadline,
    String? status,
  }) {
    return ProjectModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      budget: budget ?? this.budget,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'clientId': clientId,
      'clientName': clientName,
      'budget': budget,
      'deadline': Timestamp.fromDate(deadline),
      'status': status,
    };
  }

  factory ProjectModel.fromMap(Map<String, dynamic> map, String docId) {
    return ProjectModel(
      id: docId,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      clientId: map['clientId'] ?? '',
      clientName: map['clientName'] ?? '',
      budget: (map['budget'] as num?)?.toDouble() ?? 0.0,
      deadline: map['deadline'] != null
          ? (map['deadline'] as Timestamp).toDate()
          : DateTime.now(),
      status: map['status'] ?? 'Pending',
    );
  }
}
