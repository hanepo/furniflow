import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/user_model.dart';
import 'package:furniflow_apps/screens/admin/user_management_screen.dart';
import 'package:furniflow_apps/screens/issues_screen.dart';
import 'package:furniflow_apps/screens/profile/change_password_screen.dart';
import 'package:furniflow_apps/services/auth_service.dart';
import 'package:furniflow_apps/services/notification_service.dart';
import 'package:furniflow_apps/widgets/role_badge.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';

class ProfileScreen extends StatefulWidget {
  final String userRole;
  const ProfileScreen({super.key, required this.userRole});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _departmentController = TextEditingController();
  final _employeeIdController = TextEditingController();
  bool _isEditing = false;
  bool _isLoading = false;
  bool _notificationsEnabled = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _departmentController.dispose();
    _employeeIdController.dispose();
    super.dispose();
  }

  void _saveChanges() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Name cannot be empty.'), backgroundColor: Colors.red));
      return;
    }
    setState(() => _isLoading = true);
    final authService = Provider.of<AuthService>(context, listen: false);
    try {
      final uid = authService.currentUser!.uid;

      // Update all fields
      await authService.updateUserFields(uid, {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
        'department': _departmentController.text.trim().isNotEmpty
            ? _departmentController.text.trim()
            : null,
        'employeeId': _employeeIdController.text.trim().isNotEmpty
            ? _employeeIdController.text.trim()
            : null,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Profile updated successfully.'),
          backgroundColor: Colors.green));

      // Refresh the screen to show updated data
      setState(() {
        _isLoading = false;
        _isEditing = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red));
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isEditing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile Settings'),
        automaticallyImplyLeading: false,
        actions: [
          if (_isEditing)
            TextButton(onPressed: _saveChanges, child: const Text('SAVE'))
          else
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => setState(() => _isEditing = true),
            ),
        ],
      ),
      body: FutureBuilder<UserModel?>(
        future: authService.getCurrentUserModel(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData) {
            return const Center(child: Text('Could not load profile.'));
          }

          final user = snapshot.data!;
          if (!_isEditing) {
            _nameController.text = user.name;
            _phoneController.text = user.phone ?? '';
            _departmentController.text = user.department ?? '';
            _employeeIdController.text = user.employeeId ?? '';
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Role Badge
                Center(
                  child: RoleBadge(role: user.role),
                ),
                const SizedBox(height: 24),

                // Basic Info
                TextFormField(
                  controller: _nameController,
                  enabled: _isEditing,
                  decoration: const InputDecoration(labelText: 'Display Name'),
                  style: GoogleFonts.poppins(fontSize: 18),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: user.email,
                  enabled: false,
                  decoration: const InputDecoration(labelText: 'Email Address'),
                  style: GoogleFonts.poppins(color: Colors.grey[600]),
                ),
                const SizedBox(height: 24),
                const Divider(),

                // Account Information Section
                _buildSectionHeader('Account Information'),
                _buildInfoCard(user),
                const SizedBox(height: 24),
                const Divider(),

                // Activity Statistics Section
                _buildSectionHeader('Activity Statistics'),
                _buildActivityStats(user),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),

                // Settings
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Change Password'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const ChangePasswordScreen(),
                    ));
                  },
                ),
                FutureBuilder<bool>(
                  future:
                      Provider.of<NotificationService>(context, listen: false)
                          .areNotificationsEnabled(user.uid),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const SizedBox.shrink();
                    }
                    if (!_isEditing) {
                      _notificationsEnabled = snapshot.data ?? false;
                    }
                    return SwitchListTile(
                      title: const Text('Push Notifications'),
                      subtitle: const Text('Receive task updates and alerts'),
                      value: _notificationsEnabled,
                      onChanged: (val) async {
                        final messenger = ScaffoldMessenger.of(context);
                        setState(() => _isLoading = true);
                        try {
                          final notificationService =
                              Provider.of<NotificationService>(context,
                                  listen: false);
                          await notificationService
                              .updateNotificationPreference(user.uid, val);

                          if (val) {
                            // Initialize notifications if enabled
                            await notificationService.initialize(user.uid);
                          }

                          if (!mounted) return;
                          setState(() => _notificationsEnabled = val);

                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(val
                                  ? 'Notifications enabled'
                                  : 'Notifications disabled'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Error: ${e.toString()}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        } finally {
                          if (mounted) {
                            setState(() => _isLoading = false);
                          }
                        }
                      },
                      secondary:
                          const Icon(Icons.notifications_active_outlined),
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Divider(),

                // Admin/Supervisor Section (only for admins and supervisors)
                if (user.role == 'admin' || user.role == 'supervisor') ...[
                  _buildSectionHeader(user.role == 'admin'
                      ? 'Admin Tools'
                      : 'Management Tools'),
                  _buildManagementSection(user.role),
                  const SizedBox(height: 24),
                  const Divider(),
                ],

                // About Section
                _buildSectionHeader('About'),
                _buildAboutSection(),

                const SizedBox(height: 40),
                if (_isLoading)
                  const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => authService.signOut(),
                  icon: const Icon(Icons.logout),
                  label: const Text('LOGOUT'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildInfoCard(UserModel user) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Phone
            if (_isEditing)
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  prefixIcon: Icon(Icons.phone),
                ),
                style: GoogleFonts.poppins(),
                keyboardType: TextInputType.phone,
              )
            else
              _buildInfoRow(Icons.phone, 'Phone', user.phone ?? 'Not set'),
            const Divider(),

            // Department
            if (_isEditing)
              TextFormField(
                controller: _departmentController,
                decoration: const InputDecoration(
                  labelText: 'Department',
                  prefixIcon: Icon(Icons.business),
                ),
                style: GoogleFonts.poppins(),
              )
            else
              _buildInfoRow(Icons.business, 'Department',
                  user.department ?? 'Not assigned'),
            const Divider(),

            // Employee ID
            if (_isEditing)
              TextFormField(
                controller: _employeeIdController,
                decoration: const InputDecoration(
                  labelText: 'Employee ID',
                  prefixIcon: Icon(Icons.badge),
                ),
                style: GoogleFonts.poppins(),
              )
            else
              _buildInfoRow(Icons.badge, 'Employee ID',
                  user.employeeId ?? 'Not assigned'),
            const Divider(),

            // Join Date (always read-only)
            _buildInfoRow(
              Icons.calendar_today,
              'Joined',
              user.joinDate != null
                  ? DateFormat('MMM dd, yyyy').format(user.joinDate!)
                  : 'Not available',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityStats(UserModel user) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                    child: _buildStatCard(
                        'Tasks Completed',
                        user.tasksCompleted.toString(),
                        Icons.check_circle,
                        Colors.green)),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildStatCard(
                        'Active Projects',
                        user.activeProjects.toString(),
                        Icons.folder_open,
                        Colors.orange)),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              Icons.access_time,
              'Last Login',
              user.lastLogin != null
                  ? DateFormat('MMM dd, yyyy HH:mm').format(user.lastLogin!)
                  : 'Never',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManagementSection(String role) {
    return Column(
      children: [
        // User Management - Admin only
        if (role == 'admin')
          ListTile(
            leading: const Icon(Icons.manage_accounts, color: Colors.red),
            title: const Text('User Management'),
            subtitle: const Text('View, edit, and delete users'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const UserManagementScreen(),
                ),
              );
            },
          ),
        // Issues & Reports - Both admin and supervisor
        ListTile(
          leading: const Icon(Icons.report_problem, color: Colors.orange),
          title: const Text('Issues & Reports'),
          subtitle: const Text('View and manage reported issues'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const IssuesScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAboutSection() {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final version =
            snapshot.hasData ? snapshot.data!.version : 'Loading...';
        final buildNumber = snapshot.hasData ? snapshot.data!.buildNumber : '';

        return Column(
          children: [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('App Version'),
              trailing: Text(
                '$version${buildNumber.isNotEmpty ? ' ($buildNumber)' : ''}',
                style: GoogleFonts.poppins(color: Colors.grey.shade600),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.business),
              title: const Text('About FurniFlow'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('About FurniFlow'),
                    content: Text(
                      'FurniFlow is a comprehensive furniture inventory and worker management system designed to streamline operations and improve efficiency.',
                      style: GoogleFonts.poppins(),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('CLOSE'),
                      ),
                    ],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Credits'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Credits'),
                    content: Text(
                      'Developed with Flutter\n\n© 2025 FurniFlow Team\nAll rights reserved.',
                      style: GoogleFonts.poppins(),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('CLOSE'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
