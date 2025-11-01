import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/issue_model.dart';
import 'package:furniflow_apps/models/notification_model.dart';
import 'package:furniflow_apps/services/auth_service.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class NotificationsScreen extends StatelessWidget {
  final String userRole;
  const NotificationsScreen({super.key, required this.userRole});

  @override
  Widget build(BuildContext context) {
    if (userRole == 'worker') {
      return Scaffold(
        appBar: AppBar(
          title: Text('Notifications',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          automaticallyImplyLeading: false,
        ),
        body: _buildWorkerNotifications(context),
      );
    } else if (userRole == 'admin' ||
        userRole == 'supervisor' ||
        userRole == 'manager') {
      return Scaffold(
        appBar: AppBar(
          title: Text('Issues & Reports',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          automaticallyImplyLeading: false,
        ),
        body: _buildManagerIssuesFeed(context),
      );
    } else {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          automaticallyImplyLeading: false,
        ),
        body: const Center(
            child: Text('Notifications are not available for your role.')),
      );
    }
  }

  // ---------------- Worker Notifications ----------------
  Widget _buildWorkerNotifications(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return StreamBuilder<List<NotificationModel>>(
      stream: firestoreService
          .getNotificationsForUser(authService.currentUser!.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_off_outlined,
                    size: 80, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text('No Notifications Yet',
                    style: GoogleFonts.poppins(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                Text('Important updates will appear here.',
                    style: GoogleFonts.poppins(color: Colors.grey)),
              ],
            ),
          );
        }

        final notifications = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final notif = notifications[index];
            return _buildNotificationCard(notif);
          },
        );
      },
    );
  }

  Widget _buildNotificationCard(NotificationModel notif) {
    IconData iconData;
    Color iconColor;

    switch (notif.type) {
      case 'warning':
        iconData = Icons.warning_amber_rounded;
        iconColor = Colors.orange;
        break;
      case 'alert':
        iconData = Icons.error_outline;
        iconColor = Colors.red;
        break;
      default:
        iconData = Icons.info_outline;
        iconColor = Colors.blue;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: notif.type == 'warning'
              ? Colors.orange.shade200
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: ListTile(
        leading: Icon(iconData, color: iconColor, size: 30),
        title: Text(notif.title,
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(notif.message, style: GoogleFonts.poppins()),
            const SizedBox(height: 4),
            Text(
              DateFormat.yMMMd().add_jm().format(notif.createdAt),
              style: GoogleFonts.poppins(
                  fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  // ---------------- Manager/Admin Issues Feed ----------------
  Widget _buildManagerIssuesFeed(BuildContext context) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return FutureBuilder<Map<String, String>>(
      future: firestoreService.getAllUsersAsMap(),
      builder: (context, userMapSnapshot) {
        if (!userMapSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final userMap = userMapSnapshot.data!;

        return StreamBuilder<List<Issue>>(
          stream: firestoreService.getAllIssues(),
          builder: (context, issueSnapshot) {
            if (issueSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!issueSnapshot.hasData || issueSnapshot.data!.isEmpty) {
              return const Center(child: Text('No issues reported yet.'));
            }

            final issues = issueSnapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: issues.length,
              itemBuilder: (context, index) {
                final issue = issues[index];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    leading: Icon(
                      Icons.warning_amber_rounded,
                      color:
                          issue.status == 'open' ? Colors.orange : Colors.grey,
                    ),
                    title: Text(
                      issue.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      'Reported by ${userMap[issue.reportedBy] ?? 'Unknown'} on ${DateFormat.yMMMd().format(issue.createdAt)}',
                      style: GoogleFonts.poppins(fontSize: 13),
                    ),
                    trailing: Text(
                      issue.status.toUpperCase(),
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: issue.status == 'open'
                            ? Colors.orange
                            : Colors.grey,
                      ),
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
