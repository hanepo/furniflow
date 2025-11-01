import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/order_model.dart';
import 'package:furniflow_apps/models/task_model.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class OrderDetailsScreen extends StatefulWidget {
  final OrderModel order;
  const OrderDetailsScreen({super.key, required this.order});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  final _addressController = TextEditingController();
  final _contactController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _addressController.text = widget.order.shippingAddress ?? '';
    _contactController.text = widget.order.contactNumber ?? '';
  }

  Future<void> _prepareForShipment() async {
    if (_addressController.text.trim().isEmpty ||
        _contactController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please fill in both address and contact number.'),
        backgroundColor: Colors.red,
      ));
      return;
    }
    setState(() => _isLoading = true);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    try {
      await firestoreService.prepareOrderForShipment(
        orderId: widget.order.id,
        address: _addressController.text.trim(),
        contact: _contactController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsShipped() async {
    setState(() => _isLoading = true);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    try {
      await firestoreService.markOrderAsShipped(widget.order.id);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    final bool isShippable = widget.order.status == 'in-production' ||
        widget.order.status == 'ready-to-ship';

    return Scaffold(
      appBar: AppBar(
        title: Text('Order for ${widget.order.customerName}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildStatusCard(),
          const SizedBox(height: 24),
          if (isShippable) ...[
            Text('Shipping Details',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                  labelText: 'Shipping Address', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contactController,
              decoration: const InputDecoration(
                  labelText: 'Contact Number', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 24),
          ],
          Text('Associated Tasks',
              style: GoogleFonts.poppins(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          _buildTasksList(firestoreService),
        ],
      ),
      bottomNavigationBar:
          _isLoading ? const LinearProgressIndicator() : _buildBottomButton(),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Status: ${widget.order.status.replaceAll('-', ' ').toUpperCase()}',
                style: GoogleFonts.poppins(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            const Divider(height: 20),
            // ✅ Keep order description
            if (widget.order.description.isNotEmpty) ...[
              Text('Description:',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              Text(widget.order.description,
                  style: GoogleFonts.poppins(fontSize: 15)),
              const SizedBox(height: 12),
            ],
            if (widget.order.shippingAddress != null)
              Text('Address: ${widget.order.shippingAddress}'),
            if (widget.order.contactNumber != null)
              Text('Contact: ${widget.order.contactNumber}'),
          ],
        ),
      ),
    );
  }

  Widget _buildTasksList(FirestoreService firestoreService) {
    return StreamBuilder<List<Task>>(
      stream: firestoreService.getTasksForOrder(widget.order.id),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tasks = snapshot.data!;
        if (tasks.isEmpty) {
          return const Text('No tasks have been linked to this order yet.');
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index];
            return ListTile(
              title: Text(task.title),
              trailing: Text(task.status),
            );
          },
        );
      },
    );
  }

  Widget? _buildBottomButton() {
    if (widget.order.status == 'in-production') {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton.icon(
          icon: const Icon(Icons.local_shipping_outlined),
          label: const Text('PREPARE FOR SHIPMENT'),
          onPressed: _prepareForShipment,
        ),
      );
    }
    if (widget.order.status == 'ready-to-ship') {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton.icon(
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('MARK AS SHIPPED'),
          onPressed: _markAsShipped,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
        ),
      );
    }
    return null; // no button if shipped
  }
}
