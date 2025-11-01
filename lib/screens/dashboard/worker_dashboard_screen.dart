import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/task_model.dart';
import 'package:furniflow_apps/services/auth_service.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:furniflow_apps/widgets/task_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class WorkerDashboardScreen extends StatelessWidget {
  const WorkerDashboardScreen({super.key});

  String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    final user = authService.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<String?>(
          future: authService.getUserDisplayName(user.uid),
          builder: (context, snapshot) {
            final name = snapshot.data ?? 'Worker';
            return Text(
              '${getGreeting()}, $name',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
            );
          },
        ),
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<List<Task>>(
        stream: firestoreService.getTasksForWorker(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final allTasks = snapshot.data!;
          final ongoingTasks =
              allTasks.where((t) => t.status != 'completed').toList();
          final pendingCount =
              allTasks.where((t) => t.status == 'pending').length;
          final inProgressCount =
              allTasks.where((t) => t.status == 'in-progress').length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildWelcomeCard(),
                const SizedBox(height: 24),
                _buildStatsRow(pendingCount, inProgressCount),
                const SizedBox(height: 24),
                Text(
                  'Your Top Priorities',
                  style: GoogleFonts.poppins(
                      fontSize: 20, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                if (ongoingTasks.isEmpty)
                  const Text("You're all caught up for now!")
                else
                  ...ongoingTasks.take(3).map((task) => TaskCard(task: task)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.task_alt, size: 80, color: Colors.green.shade400),
          const SizedBox(height: 16),
          Text('All tasks completed!',
              style: GoogleFonts.poppins(
                  fontSize: 22, fontWeight: FontWeight.bold)),
          Text('Nice work.',
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Card(
      elevation: 0,
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            const Icon(Icons.wb_sunny_outlined, color: Colors.blue, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ready to Go?',
                      style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800)),
                  Text('Your tasks are waiting for you.',
                      style: GoogleFonts.poppins(color: Colors.blue.shade700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(int pending, int inProgress) {
    return Row(
      children: [
        Expanded(
            child:
                _buildStatCard('Pending', pending.toString(), Colors.orange)),
        const SizedBox(width: 16),
        Expanded(
            child: _buildStatCard(
                'In Progress', inProgress.toString(), Colors.blue)),
      ],
    );
  }

  Widget _buildStatCard(String title, String count, Color color) {
    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(count,
                style: GoogleFonts.poppins(
                    fontSize: 28, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(title,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
