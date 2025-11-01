import 'package:cloud_firestore/cloud_firestore.dart';

class Issue {
  final String id;
  final String description;
  final String? photoUrl;
  final String reportedBy;
  final DateTime createdAt;
  final String status;
  final String taskId;

  Issue({
    required this.id,
    required this.description,
    this.photoUrl,
    required this.reportedBy,
    required this.createdAt,
    required this.status,
    required this.taskId,
  });

  // This factory constructor was missing. It's needed to create an Issue object from Firestore data.
  factory Issue.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Issue(
      id: doc.id,
      description: data['description'] ?? '',
      photoUrl: data['photoUrl'],
      reportedBy: data['reportedBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      status: data['status'] ?? 'open',
      taskId: data['taskId'] ?? '',
    );
  }
}
