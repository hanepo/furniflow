import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/user_model.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:furniflow_apps/widgets/summary_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('Admin Home',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary Cards Grid
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.9,
              children: [
                SummaryCard(
                    title: 'Total Users',
                    stream: firestoreService.getAllUsers(),
                    icon: Icons.group,
                    color: Colors.blue),
                SummaryCard(
                    title: 'Total Tasks',
                    stream: firestoreService.getAllTasks(),
                    icon: Icons.list_alt,
                    color: Colors.orange),
                SummaryCard(
                    title: 'Open Issues',
                    stream: firestoreService.getAllIssues().map((issues) =>
                        issues.where((i) => i.status == 'open').toList()),
                    icon: Icons.warning_amber,
                    color: Colors.red),
              ],
            ),
            const SizedBox(height: 24),

            // User Management Section
            Text('User Management',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            _buildUserList(firestoreService),
          ],
        ),
      ),
    );
  }

  Widget _buildUserList(FirestoreService firestoreService) {
    return StreamBuilder<List<UserModel>>(
      stream: firestoreService.getAllUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Text('No users found.');
        }

        final users = snapshot.data!;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(user.name,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                subtitle: Text(user.email),
                trailing: Text(
                  user.role.toUpperCase(),
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      color: _getRoleColor(user.role)),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.red;
      case 'supervisor':
        return Colors.blue;
      case 'worker':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
