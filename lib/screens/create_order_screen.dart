import 'package:flutter/material.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class CreateOrderScreen extends StatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customerNameController = TextEditingController();
  final _descriptionController = TextEditingController(); // <-- NEW CONTROLLER
  bool _isLoading = false;

  Future<void> _submitOrder() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);
      try {
        // Pass both name and description to the service
        await firestoreService.createOrder(
          customerName: _customerNameController.text.trim(),
          description: _descriptionController.text.trim(), // <-- NEW
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Order created successfully!'),
                backgroundColor: Colors.green),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Failed to create order: $e'),
                backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Create New Order', style: GoogleFonts.poppins()),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _customerNameController,
                decoration: const InputDecoration(labelText: 'Customer Name'),
                validator: (value) => value!.trim().isEmpty
                    ? 'Please enter a customer name'
                    : null,
              ),
              const SizedBox(height: 16),
              // --- NEW DESCRIPTION FIELD ---
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Order Description',
                  hintText: 'e.g., 100 logs cut into 2 pieces each',
                ),
                maxLines: 4,
                validator: (value) =>
                    value!.trim().isEmpty ? 'Please enter a description' : null,
              ),
              const SizedBox(height: 32),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submitOrder,
                      child: const Text('CREATE ORDER'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
