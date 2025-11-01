import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/order_model.dart';
import 'package:furniflow_apps/screens/create_order_screen.dart';
import 'package:furniflow_apps/screens/order_details_screen.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Customer Orders',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          automaticallyImplyLeading: false,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'In Production'),
              Tab(text: 'Ready to Ship'),
              Tab(text: 'Shipped'),
            ],
          ),
        ),
        body: StreamBuilder<List<OrderModel>>(
          stream: firestoreService.getAllOrders(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(child: Text('No orders created yet.'));
            }

            final orders = snapshot.data!;
            final inProduction =
                orders.where((o) => o.status == 'in-production').toList();
            final readyToShip =
                orders.where((o) => o.status == 'ready-to-ship').toList();
            final shipped = orders.where((o) => o.status == 'shipped').toList();

            return TabBarView(
              children: [
                _buildOrderList(context, inProduction,
                    'No orders are currently in production.'),
                _buildOrderList(
                    context, readyToShip, 'No orders are ready for shipment.'),
                _buildOrderList(
                    context, shipped, 'No orders have been shipped yet.'),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateOrderScreen())),
          icon: const Icon(Icons.add),
          label: const Text('New Order'),
        ),
      ),
    );
  }

  Widget _buildOrderList(
      BuildContext context, List<OrderModel> orders, String emptyMessage) {
    if (orders.isEmpty) {
      return Center(
          child: Text(emptyMessage,
              style: GoogleFonts.poppins(color: Colors.grey)));
    }
    return ListView.builder(
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListTile(
            title: Text(order.customerName,
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
            subtitle:
                Text('Created: ${DateFormat.yMMMd().format(order.createdAt)}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => OrderDetailsScreen(order: order),
              ));
            },
          ),
        );
      },
    );
  }
}
