import 'package:flutter/material.dart';
import 'package:furniflow_apps/screens/dashboard/admin_dashboard_screen.dart';
import 'package:furniflow_apps/screens/dashboard/supervisor_dashboard_screen.dart';
import 'package:furniflow_apps/screens/dashboard/worker_dashboard_screen.dart';
import 'package:furniflow_apps/screens/notifications_screen.dart';
import 'package:furniflow_apps/screens/profile_screen.dart';
import 'package:furniflow_apps/screens/tasks_screen.dart';
import 'package:furniflow_apps/screens/orders_screen.dart';

class MainScreen extends StatefulWidget {
  final String userRole;

  const MainScreen({super.key, required this.userRole});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;
  late final List<BottomNavigationBarItem> _navItems;

  @override
  void initState() {
    super.initState();
    final roleSpecifics = _buildNavItemsForRole(widget.userRole);
    _pages = roleSpecifics['pages'] as List<Widget>;
    _navItems = roleSpecifics['items'] as List<BottomNavigationBarItem>;
  }

  Map<String, dynamic> _buildNavItemsForRole(String role) {
    // Common pages
    List<Widget> pages = [
      _getHomeScreenForRole(role),
      TasksScreen(userRole: role),
      NotificationsScreen(userRole: role),
    ];
    List<BottomNavigationBarItem> items = [
      const BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home),
        label: 'Home',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.list_alt_outlined),
        activeIcon: Icon(Icons.list_alt),
        label: 'Tasks',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.notifications_outlined),
        activeIcon: Icon(Icons.notifications),
        label: 'Notifications',
      ),
    ];

    // Add Orders tab for Admin & Supervisor
    if (role == 'admin' || role == 'supervisor') {
      pages.insert(2, const OrdersScreen());
      items.insert(
        2,
        const BottomNavigationBarItem(
          icon: Icon(Icons.local_shipping_outlined),
          activeIcon: Icon(Icons.local_shipping),
          label: 'Orders',
        ),
      );
    }

    // Profile at the end
    pages.add(ProfileScreen(userRole: role));
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.person_outline),
        activeIcon: Icon(Icons.person),
        label: 'Profile',
      ),
    );

    return {'pages': pages, 'items': items};
  }

  Widget _getHomeScreenForRole(String role) {
    switch (role) {
      case 'admin':
        return const AdminDashboardScreen();
      case 'supervisor':
        return const SupervisorDashboardScreen();
      case 'worker':
        return const WorkerDashboardScreen();
      default:
        return const Center(child: Text('Unknown Role'));
    }
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        items: _navItems,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed, // supports more than 3 items
        backgroundColor: Colors.white,
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: Colors.grey[600],
        showUnselectedLabels: true,
      ),
    );
  }
}
