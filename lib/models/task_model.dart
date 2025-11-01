import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  final String id;
  final String title;
  final String description;
  final DateTime deadline;
  final String priority;
  final String status;
  final String assignedTo;
  final String assignedBy;
  final DateTime createdAt;
  final String? orderId; // <-- NEW FIELD

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.deadline,
    required this.priority,
    required this.status,
    required this.assignedTo,
    required this.assignedBy,
    required this.createdAt,
    this.orderId, // <-- NEW FIELD
  });

  factory Task.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Task(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      deadline: (data['deadline'] as Timestamp).toDate(),
      priority: data['priority'] ?? 'medium',
      status: data['status'] ?? 'pending',
      assignedTo: data['assignedTo'] ?? '',
      assignedBy: data['assignedBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      orderId: data['orderId'], // <-- NEW FIELD
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'deadline': deadline,
      'priority': priority,
      'status': status,
      'assignedTo': assignedTo,
      'assignedBy': assignedBy,
      'createdAt': createdAt,
      'orderId': orderId, // <-- NEW FIELD
    };
  }
}
