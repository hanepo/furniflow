import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/task_model.dart';
import 'package:furniflow_apps/screens/report_issue_screen.dart';
import 'package:furniflow_apps/services/auth_service.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final bool isUrgent;

  const TaskCard({
    super.key,
    required this.task,
    this.isUrgent = false,
  });

  Color _getStatusColor(String status) {
    switch (status) {
      case 'in-progress':
        return Colors.blue.shade700;
      case 'completed':
        return Colors.green.shade700;
      case 'pending':
      default:
        return Colors.orange.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    Provider.of<AuthService>(context, listen: false);

    return Card(
      elevation: isUrgent ? 4.0 : 1.0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isUrgent
            ? BorderSide(color: Theme.of(context).primaryColor, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.title,
              style: GoogleFonts.poppins(
                  fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              task.description,
              style: GoogleFonts.poppins(color: Colors.grey.shade600),
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(Icons.calendar_today,
                    size: 16, color: Colors.grey.shade700),
                const SizedBox(width: 8),
                Text(
                  'Due: ${DateFormat.yMMMd().format(task.deadline)}',
                  style: GoogleFonts.poppins(),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(task.status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    task.status.toUpperCase(),
                    style: GoogleFonts.poppins(
                      color: _getStatusColor(task.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (task.status != 'completed')
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: Text(
                      'Report Issue',
                      style: GoogleFonts.poppins(fontSize: 12),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (context) =>
                            ReportIssueScreen(taskId: task.id),
                      ));
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                  ),
                  _buildStatusButton(context, firestoreService),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusButton(
      BuildContext context, FirestoreService firestoreService) {
    if (task.status == 'pending') {
      return ElevatedButton.icon(
        icon: const Icon(Icons.play_arrow, size: 18),
        label: Text(
          'Start Task',
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        onPressed: () =>
            firestoreService.updateTaskStatus(task.id, 'in-progress'),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      );
    }
    if (task.status == 'in-progress') {
      return ElevatedButton.icon(
        icon: const Icon(Icons.check_circle, size: 18),
        label: Text(
          'Mark as Completed',
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        onPressed: () =>
            firestoreService.updateTaskStatus(task.id, 'completed'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green.shade600,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
