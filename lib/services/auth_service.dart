import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:furniflow_apps/models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // get current user
  User? get currentUser => _auth.currentUser;

  // auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // sign in
  Future<UserCredential> signInWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
          email: email, password: password);

      // Update last login timestamp
      if (credential.user != null) {
        await updateLastLogin(credential.user!.uid);
      }

      return credential;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // register
  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String name,
    required String role,
  }) async {
    try {
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Save user info in a separate collection
      final now = Timestamp.now();
      await _db.collection('users').doc(userCredential.user!.uid).set({
        'name': name,
        'email': email,
        'role': role,
        'createdAt': now,
        'joinDate': now,
        'lastLogin': now,
        'tasksCompleted': 0,
        'activeProjects': 0,
      });
      return userCredential;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // get user role
  Future<String?> getUserRole(String uid) async {
    try {
      DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return (doc.data() as Map<String, dynamic>)['role'];
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching user role: $e");
      return null;
    }
  }

  // Get current user's profile data as a UserModel
  Future<UserModel?> getCurrentUserModel() async {
    if (currentUser == null) return null;
    try {
      DocumentSnapshot doc =
          await _db.collection('users').doc(currentUser!.uid).get();
      return UserModel.fromFirestore(doc);
    } catch (e) {
      debugPrint("Error fetching user profile: $e");
      return null;
    }
  }

  // Get just the display name for greetings
  Future<String?> getUserDisplayName(String uid) async {
    try {
      DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return (doc.data() as Map<String, dynamic>)['name'];
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching display name: $e");
      return 'User';
    }
  }

  // CORRECTED: update user profile requires the user's ID and new name
  Future<void> updateUserProfile(String uid, String name) async {
    try {
      await _db.collection('users').doc(uid).update({'name': name});
    } catch (e) {
      debugPrint("Error updating profile: $e");
      rethrow;
    }
  }

  // Update user profile fields (phone, department, employeeId)
  Future<void> updateUserFields(String uid, Map<String, dynamic> fields) async {
    try {
      await _db.collection('users').doc(uid).update(fields);
    } catch (e) {
      debugPrint("Error updating user fields: $e");
      rethrow;
    }
  }

  // Update last login timestamp
  Future<void> updateLastLogin(String uid) async {
    try {
      await _db.collection('users').doc(uid).update({
        'lastLogin': Timestamp.now(),
      });
    } catch (e) {
      debugPrint("Error updating last login: $e");
    }
  }

  // Increment tasks completed
  Future<void> incrementTasksCompleted(String uid) async {
    try {
      await _db.collection('users').doc(uid).update({
        'tasksCompleted': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint("Error incrementing tasks: $e");
    }
  }

  // Update active projects count
  Future<void> updateActiveProjects(String uid, int count) async {
    try {
      await _db.collection('users').doc(uid).update({
        'activeProjects': count,
      });
    } catch (e) {
      debugPrint("Error updating active projects: $e");
    }
  }

  // change password
  Future<void> changePassword(String newPassword) async {
    await currentUser!.updatePassword(newPassword);
  }

  // ADMIN METHODS

  // Get all users (admin only)
  Future<List<UserModel>> getAllUsers() async {
    try {
      QuerySnapshot snapshot = await _db.collection('users').get();
      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    } catch (e) {
      debugPrint("Error fetching all users: $e");
      rethrow;
    }
  }

  // Delete user (admin only)
  Future<void> deleteUser(String uid) async {
    try {
      // Delete user document from Firestore
      await _db.collection('users').doc(uid).delete();

      // Note: Deleting from Firebase Auth requires Admin SDK on backend
      // For now, we only delete from Firestore
      // You may want to implement a Cloud Function to delete from Auth
    } catch (e) {
      debugPrint("Error deleting user: $e");
      rethrow;
    }
  }

  // Get user by ID (admin only)
  Future<UserModel?> getUserById(String uid) async {
    try {
      DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching user by ID: $e");
      return null;
    }
  }
}
