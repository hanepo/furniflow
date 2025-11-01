import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart' hide Task;
import 'package:flutter/foundation.dart';
import 'package:furniflow_apps/models/issue_model.dart';
import 'package:furniflow_apps/models/notification_model.dart';
import 'package:furniflow_apps/models/task_model.dart';
import 'package:furniflow_apps/models/user_model.dart';
import 'package:furniflow_apps/models/order_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // -------------------- Worker Methods --------------------

  // Get tasks assigned to a specific worker
  Stream<List<Task>> getTasksForWorker(String workerId) {
    return _db
        .collection('tasks')
        .where('assignedTo', isEqualTo: workerId)
        .orderBy('deadline', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Task.fromFirestore(doc)).toList());
  }

  // Update task status only
  Future<void> updateTaskStatus(String taskId, String newStatus) async {
    await _db.collection('tasks').doc(taskId).update({'status': newStatus});

    // If task is being marked as completed, increment the user's tasksCompleted count
    if (newStatus == 'completed') {
      final taskDoc = await _db.collection('tasks').doc(taskId).get();
      if (taskDoc.exists) {
        final task = Task.fromFirestore(taskDoc);
        await _db.collection('users').doc(task.assignedTo).update({
          'tasksCompleted': FieldValue.increment(1),
        });
      }
    }
  }

  // Report a new issue
  Future<void> reportIssue({
    required String description,
    File? photo,
    required String reportedBy,
    required String taskId,
  }) async {
    String? photoUrl;

    if (photo != null) {
      final photoRef = _storage
          .ref()
          .child('issue_photos')
          .child('${DateTime.now().toIso8601String()}.jpg');
      await photoRef.putFile(photo);
      photoUrl = await photoRef.getDownloadURL();
    }

    await _db.collection('issues').add({
      'description': description,
      'photoUrl': photoUrl,
      'reportedBy': reportedBy,
      'createdAt': Timestamp.now(),
      'status': 'open',
      'taskId': taskId,
    });
  }

  // -------------------- Task Management --------------------

  // Get all tasks (overview for admin/supervisor)
  Stream<List<Task>> getAllTasks() {
    return _db
        .collection('tasks')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Task.fromFirestore(doc)).toList());
  }

  // Create a new task (with optional orderId link)
  Future<void> createTask({
    required String title,
    required String description,
    required DateTime deadline,
    required String priority,
    required String assignedTo,
    required String assignedBy,
    String? orderId,
  }) async {
    await _db.collection('tasks').add({
      'title': title,
      'description': description,
      'deadline': Timestamp.fromDate(deadline),
      'priority': priority,
      'status': 'pending',
      'assignedTo': assignedTo,
      'assignedBy': assignedBy,
      'orderId': orderId,
      'createdAt': Timestamp.now(),
    });
  }

  // Update an entire task document
  Future<void> updateTask(Task task) async {
    await _db.collection('tasks').doc(task.id).update(task.toMap());
  }

  // Delete a task
  Future<void> deleteTask(String taskId) async {
    try {
      await _db.collection('tasks').doc(taskId).delete();
    } catch (e) {
      debugPrint("Error deleting task: $e");
      rethrow;
    }
  }

  // Get a single task by ID
  Future<Task?> getTaskById(String taskId) async {
    try {
      final doc = await _db.collection('tasks').doc(taskId).get();
      if (doc.exists) {
        return Task.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint("Error getting task: $e");
      return null;
    }
  }

  // Get tasks by order
  Stream<List<Task>> getTasksForOrder(String orderId) {
    return _db
        .collection('tasks')
        .where('orderId', isEqualTo: orderId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Task.fromFirestore(doc)).toList());
  }

  // -------------------- Issues --------------------

  Stream<List<Issue>> getAllIssues() {
    return _db
        .collection('issues')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Issue.fromFirestore(doc)).toList());
  }

  Future<void> updateIssueStatus(String issueId, String newStatus) async {
    await _db.collection('issues').doc(issueId).update({'status': newStatus});
  }

  Future<void> deleteIssue(String issueId) async {
    await _db.collection('issues').doc(issueId).delete();
  }

  // -------------------- Users --------------------

  Future<List<UserModel>> getAllWorkers() async {
    final snapshot =
        await _db.collection('users').where('role', isEqualTo: 'worker').get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  Stream<List<UserModel>> getAllUsers() {
    return _db
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList());
  }

  Future<void> deleteUser(String uid) async {
    await _db.collection('users').doc(uid).delete();
  }

  Future<Map<String, String>> getAllUsersAsMap() async {
    final snapshot = await _db.collection('users').get();
    final userMap = <String, String>{};
    for (var doc in snapshot.docs) {
      userMap[doc.id] = doc.data()['name'] ?? 'Unknown';
    }
    return userMap;
  }

  Future<String?> getUserNameById(String userId) async {
    try {
      final doc = await _db.collection('users').doc(userId).get();
      if (doc.exists) {
        return doc.data()?['name'] ?? 'Unknown User';
      }
      return null;
    } catch (e) {
      debugPrint("Error getting user name: $e");
      return null;
    }
  }

  // -------------------- Notifications --------------------

  Future<void> sendNotification({
    required String recipientId,
    required String title,
    required String message,
    String type = 'info',
  }) async {
    await _db.collection('notifications').add({
      'recipientId': recipientId,
      'title': title,
      'message': message,
      'type': type,
      'isRead': false,
      'createdAt': Timestamp.now(),
    });
  }

  // Alias for clarity
  Future<void> createNotification({
    required String recipientId,
    required String title,
    required String message,
    String type = 'info',
  }) async {
    return sendNotification(
      recipientId: recipientId,
      title: title,
      message: message,
      type: type,
    );
  }

  Stream<List<NotificationModel>> getNotificationsForUser(String userId) {
    return _db
        .collection('notifications')
        .where('recipientId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromFirestore(doc))
            .toList());
  }

  // -------------------- Orders --------------------

  // Gets ALL orders for the main overview screen
  Stream<List<OrderModel>> getAllOrders() {
    return _db
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList());
  }

  // Gets ONLY "in-production" or "ready-to-ship" orders for dropdowns
  Future<List<OrderModel>> getOpenOrders() async {
    final snapshot = await _db
        .collection('orders')
        .where('status', whereIn: ['in-production', 'ready-to-ship']).get();
    return snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();
  }

  Future<void> createOrder({
    required String customerName,
    required String description,
  }) async {
    await _db.collection('orders').add({
      'customerName': customerName,
      'description': description,
      'status': 'in-production',
      'createdAt': Timestamp.now(),
      'shippingAddress': null,
      'contactNumber': null,
      'shippedAt': null,
    });
  }

  Future<void> prepareOrderForShipment({
    required String orderId,
    required String address,
    required String contact,
  }) async {
    await _db.collection('orders').doc(orderId).update({
      'shippingAddress': address,
      'contactNumber': contact,
      'status': 'ready-to-ship',
    });
  }

  Future<void> markOrderAsShipped(String orderId) async {
    await _db.collection('orders').doc(orderId).update({
      'status': 'shipped',
      'shippedAt': Timestamp.now(),
    });
  }

  // -------------------- Activity Statistics --------------------

  // Get count of completed tasks for a specific user
  Future<int> getCompletedTasksCount(String userId) async {
    final snapshot = await _db
        .collection('tasks')
        .where('assignedTo', isEqualTo: userId)
        .where('status', isEqualTo: 'completed')
        .get();
    return snapshot.docs.length;
  }

  // Get count of active projects (orders with pending/in-progress tasks) for a user
  Future<int> getActiveProjectsCount(String userId) async {
    // Get all tasks assigned to this user that are not completed
    final tasksSnapshot = await _db
        .collection('tasks')
        .where('assignedTo', isEqualTo: userId)
        .where('status', whereIn: ['pending', 'in-progress']).get();

    // Extract unique order IDs
    final Set<String> uniqueOrderIds = {};
    for (var doc in tasksSnapshot.docs) {
      final orderId = doc.data()['orderId'];
      if (orderId != null && orderId.isNotEmpty) {
        uniqueOrderIds.add(orderId);
      }
    }

    return uniqueOrderIds.length;
  }

  // Update user's activity statistics
  Future<void> updateUserActivityStats(String userId) async {
    final completedCount = await getCompletedTasksCount(userId);
    final activeProjectsCount = await getActiveProjectsCount(userId);

    await _db.collection('users').doc(userId).update({
      'tasksCompleted': completedCount,
      'activeProjects': activeProjectsCount,
    });
  }
}
