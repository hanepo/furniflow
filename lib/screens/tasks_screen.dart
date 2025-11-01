import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/task_model.dart';
import 'package:furniflow_apps/screens/edit_task_screen.dart';
import 'package:furniflow_apps/services/auth_service.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:furniflow_apps/widgets/task_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class TasksScreen extends StatefulWidget {
  final String userRole;
  const TasksScreen({super.key, required this.userRole});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Show delete confirmation dialog
  Future<void> _showDeleteDialog(BuildContext context, String taskId) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Deletion'),
          content: const Text(
              'Are you sure you want to delete this task? This action cannot be undone.'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: const Text('Delete'),
              onPressed: () {
                final firestoreService =
                    Provider.of<FirestoreService>(context, listen: false);
                firestoreService.deleteTask(taskId);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final bool isManager =
        widget.userRole == 'admin' || widget.userRole == 'supervisor';

    // Worker View → TO DO & COMPLETED Tabs
    if (!isManager) {
      return DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('My Work Log'),
            automaticallyImplyLeading: false,
            bottom: const TabBar(
              tabs: [
                Tab(text: 'TO DO'),
                Tab(text: 'COMPLETED'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildWorkerTaskList(context,
                  workerId: authService.currentUser!.uid, showCompleted: false),
              _buildWorkerTaskList(context,
                  workerId: authService.currentUser!.uid, showCompleted: true),
            ],
          ),
        ),
      );
    }

    // Manager View → ONGOING & HISTORY Tabs
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('All Tasks'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'ONGOING'),
              Tab(text: 'HISTORY'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search by task or worker...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                ),
                onChanged: (value) =>
                    setState(() => _searchQuery = value.toLowerCase()),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildManagerTaskList(context, isHistory: false),
                  _buildManagerTaskList(context, isHistory: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Worker tasks list with filtering for TO DO / COMPLETED
  Widget _buildWorkerTaskList(BuildContext context,
      {required String workerId, required bool showCompleted}) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return StreamBuilder<List<Task>>(
      stream: firestoreService.getTasksForWorker(workerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
              child: Text(showCompleted
                  ? 'No completed tasks yet.'
                  : 'No tasks to do!'));
        }

        final tasks = snapshot.data!.where((task) {
          return showCompleted
              ? task.status == 'completed'
              : task.status != 'completed';
        }).toList();

        if (tasks.isEmpty) {
          return Center(
              child: Text(showCompleted
                  ? 'No completed tasks yet.'
                  : 'No tasks to do!'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8.0),
          itemCount: tasks.length,
          itemBuilder: (context, index) => TaskCard(task: tasks[index]),
        );
      },
    );
  }

  // Manager tasks list (ongoing/history + search + edit/delete)
  Widget _buildManagerTaskList(BuildContext context,
      {required bool isHistory}) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    return FutureBuilder<Map<String, String>>(
      future: firestoreService.getAllUsersAsMap(),
      builder: (context, userMapSnapshot) {
        if (!userMapSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final userMap = userMapSnapshot.data!;

        return StreamBuilder<List<Task>>(
          stream: firestoreService.getAllTasks(),
          builder: (context, taskSnapshot) {
            if (taskSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!taskSnapshot.hasData || taskSnapshot.data!.isEmpty) {
              return const Center(child: Text('No tasks found.'));
            }

            final filteredTasks = taskSnapshot.data!.where((task) {
              final statusMatch = isHistory
                  ? task.status == 'completed'
                  : task.status != 'completed';
              if (!statusMatch) return false;

              final titleMatch =
                  task.title.toLowerCase().contains(_searchQuery);
              final workerName = userMap[task.assignedTo]?.toLowerCase() ?? '';
              final workerMatch = workerName.contains(_searchQuery);
              return titleMatch || workerMatch;
            }).toList();

            if (filteredTasks.isEmpty) {
              return Center(
                  child: Text(isHistory
                      ? 'No completed tasks found.'
                      : 'No ongoing tasks found.'));
            }

            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: filteredTasks.length,
              itemBuilder: (context, index) {
                final task = filteredTasks[index];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: ListTile(
                    title: Text(task.title,
                        style:
                            GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        'To: ${userMap[task.assignedTo] ?? 'Unknown'} | Status: ${task.status}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => EditTaskScreen(task: task),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.redAccent),
                          onPressed: () => _showDeleteDialog(context, task.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
