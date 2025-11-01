import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/order_model.dart';
import 'package:furniflow_apps/models/user_model.dart';
import 'package:furniflow_apps/services/auth_service.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CreateTaskScreen extends StatefulWidget {
  const CreateTaskScreen({super.key});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  DateTime? _selectedDate;
  String _selectedPriority = 'medium';
  String? _selectedWorkerId;
  String? _selectedOrderId;
  bool _isLoading = false;

  Future<void> _pickDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null && pickedDate != _selectedDate) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  void _submitTask() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedDate == null || _selectedWorkerId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill all required fields.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      setState(() => _isLoading = true);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);

      try {
        await firestoreService.createTask(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          deadline: _selectedDate!,
          priority: _selectedPriority,
          assignedTo: _selectedWorkerId!,
          assignedBy: authService.currentUser!.uid,
          orderId: _selectedOrderId,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Task created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create task: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('Create New Task', style: GoogleFonts.poppins()),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Task Title'),
                validator: (value) =>
                    value!.isEmpty ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration:
                    const InputDecoration(labelText: 'Task Description'),
                maxLines: 3,
                validator: (value) =>
                    value!.isEmpty ? 'Please enter a description' : null,
              ),
              const SizedBox(height: 24),

              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text(
                  _selectedDate == null
                      ? 'Select Deadline *'
                      : 'Deadline: ${DateFormat.yMMMd().format(_selectedDate!)}',
                ),
                onTap: _pickDate,
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _selectedPriority,
                decoration: const InputDecoration(labelText: 'Priority'),
                items: const [
                  DropdownMenuItem(value: 'low', child: Text('Low')),
                  DropdownMenuItem(value: 'medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'high', child: Text('High')),
                ],
                onChanged: (value) {
                  setState(() => _selectedPriority = value!);
                },
              ),
              const SizedBox(height: 16),

              /// ✅ UPDATED: Using getOpenOrders() instead of getAllOrders()
              FutureBuilder<List<OrderModel>>(
                future: firestoreService.getOpenOrders(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const SizedBox.shrink();
                  }
                  final orders = snapshot.data!;
                  return DropdownButtonFormField<String?>(
                    initialValue: _selectedOrderId,
                    decoration: const InputDecoration(
                      labelText: 'Link to Customer Order (Optional)',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('None'),
                      ),
                      ...orders.map((order) {
                        return DropdownMenuItem(
                          value: order.id,
                          child: Text(order.customerName),
                        );
                      }),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedOrderId = value);
                    },
                  );
                },
              ),
              const SizedBox(height: 16),

              FutureBuilder<List<UserModel>>(
                future: firestoreService.getAllWorkers(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final workers = snapshot.data!;
                  return DropdownButtonFormField<String>(
                    initialValue: _selectedWorkerId,
                    decoration:
                        const InputDecoration(labelText: 'Assign to Worker *'),
                    items: workers.map((worker) {
                      return DropdownMenuItem(
                        value: worker.uid,
                        child: Text(worker.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedWorkerId = value);
                    },
                    validator: (value) =>
                        value == null ? 'Please select a worker' : null,
                  );
                },
              ),
              const SizedBox(height: 32),

              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submitTask,
                      child: const Text('CREATE TASK'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
