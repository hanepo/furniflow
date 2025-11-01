import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/task_model.dart';
import 'package:furniflow_apps/screens/create_task_screen.dart';
import 'package:furniflow_apps/screens/edit_task_screen.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

// Convert to StatefulWidget to fetch and hold the user map
class SupervisorDashboardScreen extends StatefulWidget {
  const SupervisorDashboardScreen({super.key});

  @override
  State<SupervisorDashboardScreen> createState() =>
      _SupervisorDashboardScreenState();
}

class _SupervisorDashboardScreenState extends State<SupervisorDashboardScreen> {
  // Store the user map in the state to avoid refetching
  late Future<Map<String, String>> _userMapFuture;

  @override
  void initState() {
    super.initState();
    // Fetch the user map only once when the widget is initialized
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    _userMapFuture = firestoreService.getAllUsersAsMap();
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('Supervisor Home',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
      ),
      body: FutureBuilder<Map<String, String>>(
        future: _userMapFuture,
        builder: (context, userMapSnapshot) {
          if (userMapSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (userMapSnapshot.hasError) {
            return Center(
                child:
                    Text('Error loading user data: ${userMapSnapshot.error}'));
          }
          final userMap = userMapSnapshot.data ?? {};

          return StreamBuilder<List<Task>>(
            stream: firestoreService.getAllTasks(),
            builder: (context, taskSnapshot) {
              if (taskSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (taskSnapshot.hasError) {
                return Center(
                    child: Text('Error loading tasks: ${taskSnapshot.error}'));
              }
              if (!taskSnapshot.hasData || taskSnapshot.data!.isEmpty) {
                return Center(
                    child: Text('No tasks created yet.',
                        style: GoogleFonts.poppins()));
              }

              final allTasks = taskSnapshot.data!;
              final ongoingTasks =
                  allTasks.where((t) => t.status != 'completed').toList();
              final pendingCount =
                  allTasks.where((t) => t.status == 'pending').length;
              final inProgressCount =
                  allTasks.where((t) => t.status == 'in-progress').length;
              final completedCount =
                  allTasks.where((t) => t.status == 'completed').length;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryCards(
                        pendingCount, inProgressCount, completedCount),
                    const SizedBox(height: 24),
                    Text('Ongoing Tasks',
                        style: GoogleFonts.poppins(
                            fontSize: 20, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: ongoingTasks.length,
                      itemBuilder: (context, index) {
                        final task = ongoingTasks[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(task.title,
                                style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w500)),
                            subtitle: Text(
                                'To: ${userMap[task.assignedTo] ?? 'Unknown'} | Status: ${task.status}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              // Navigate to the edit screen when tapped
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (context) =>
                                    EditTaskScreen(task: task),
                              ));
                            },
                          ),
                        );
                      },
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(MaterialPageRoute(
            builder: (context) => const CreateTaskScreen(),
          ));
        },
        icon: const Icon(Icons.add),
        label: const Text('Create Task'),
      ),
    );
  }

  Widget _buildSummaryCards(int pending, int inProgress, int completed) {
    // ... This widget is correct from the previous step
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.1,
      children: [
        _buildSummaryCard('Pending', pending.toString(), Colors.orange),
        _buildSummaryCard('In Progress', inProgress.toString(), Colors.blue),
        _buildSummaryCard('Completed', completed.toString(), Colors.green),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String count, Color color) {
    // ... This widget is correct from the previous step
    return Card(
      color: color.withValues(alpha: 0.15),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(count,
                style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color.withValues(alpha: 0.8))),
            const SizedBox(height: 4),
            Text(title,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    color: color.withValues(alpha: 0.9))),
          ],
        ),
      ),
    );
  }
}
