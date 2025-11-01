import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String name;
  final String role; // 'worker', 'supervisor', 'admin'
  final String? phone;
  final String? department;
  final String? employeeId;
  final DateTime? joinDate;
  final DateTime? lastLogin;
  final int tasksCompleted;
  final int activeProjects;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.phone,
    this.department,
    this.employeeId,
    this.joinDate,
    this.lastLogin,
    this.tasksCompleted = 0,
    this.activeProjects = 0,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      role: data['role'] ?? 'worker',
      phone: data['phone'],
      department: data['department'],
      employeeId: data['employeeId'],
      joinDate: data['joinDate'] != null
          ? (data['joinDate'] as Timestamp).toDate()
          : null,
      lastLogin: data['lastLogin'] != null
          ? (data['lastLogin'] as Timestamp).toDate()
          : null,
      tasksCompleted: data['tasksCompleted'] ?? 0,
      activeProjects: data['activeProjects'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'role': role,
      'phone': phone,
      'department': department,
      'employeeId': employeeId,
      'joinDate': joinDate != null ? Timestamp.fromDate(joinDate!) : null,
      'lastLogin': lastLogin != null ? Timestamp.fromDate(lastLogin!) : null,
      'tasksCompleted': tasksCompleted,
      'activeProjects': activeProjects,
    };
  }
}
