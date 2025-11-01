import 'package:flutter/material.dart';
import 'package:furniflow_apps/models/task_model.dart';
import 'package:furniflow_apps/models/user_model.dart';
import 'package:furniflow_apps/services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class EditTaskScreen extends StatefulWidget {
  final Task task;
  const EditTaskScreen({super.key, required this.task});

  @override
  State<EditTaskScreen> createState() => _EditTaskScreenState();
}

class _EditTaskScreenState extends State<EditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;

  late DateTime _selectedDate;
  late String _selectedPriority;
  late String _selectedStatus;
  late String _selectedWorkerId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController =
        TextEditingController(text: widget.task.description);
    _selectedDate = widget.task.deadline;
    _selectedPriority = widget.task.priority;
    _selectedStatus = widget.task.status;
    _selectedWorkerId = widget.task.assignedTo;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate != null && pickedDate != _selectedDate) {
      setState(() => _selectedDate = pickedDate);
    }
  }

  Future<void> _updateTask() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      final firestoreService =
          Provider.of<FirestoreService>(context, listen: false);

      final updatedTask = Task(
        id: widget.task.id,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        deadline: _selectedDate,
        priority: _selectedPriority,
        status: _selectedStatus,
        assignedTo: _selectedWorkerId,
        assignedBy: widget.task.assignedBy,
        createdAt: widget.task.createdAt,
      );

      try {
        await firestoreService.updateTask(updatedTask);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Task updated successfully!'),
                backgroundColor: Colors.green),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Failed to update task: $e'),
                backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendWarning() async {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      await firestoreService.createNotification(
        recipientId: _selectedWorkerId,
        title: 'Task Deadline Reminder',
        message:
            'Your task "${widget.task.title}" is due soon. Please ensure it is completed on time.',
        type: 'warning',
      );
      scaffoldMessenger.showSnackBar(
        const SnackBar(
            content: Text('Warning sent to worker.'),
            backgroundColor: Colors.orange),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
            content: Text('Failed to send warning: $e'),
            backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Task',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        actions: [
          if (!_isLoading)
            IconButton(
                icon: const Icon(Icons.save_alt_outlined),
                onPressed: _updateTask)
          else
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white)),
            ),
        ],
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
                    value!.isEmpty ? 'Title cannot be empty' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration:
                    const InputDecoration(labelText: 'Task Description'),
                maxLines: 3,
                validator: (value) =>
                    value!.isEmpty ? 'Description cannot be empty' : null,
              ),
              const SizedBox(height: 24),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text(
                    'Deadline: ${DateFormat.yMMMd().format(_selectedDate)}'),
                onTap: _pickDate,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedStatus,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(
                      value: 'in-progress', child: Text('In Progress')),
                  DropdownMenuItem(
                      value: 'completed', child: Text('Completed')),
                ],
                onChanged: (value) => setState(() => _selectedStatus = value!),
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
                onChanged: (value) =>
                    setState(() => _selectedPriority = value!),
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
                        const InputDecoration(labelText: 'Assign to Worker'),
                    items: workers.map((worker) {
                      return DropdownMenuItem(
                          value: worker.uid, child: Text(worker.name));
                    }).toList(),
                    onChanged: (value) =>
                        setState(() => _selectedWorkerId = value!),
                  );
                },
              ),
              const SizedBox(height: 32),
              if (_selectedStatus != 'completed')
                OutlinedButton.icon(
                  icon: const Icon(Icons.warning_amber_rounded),
                  label: const Text('Send Due Date Warning'),
                  onPressed: _sendWarning,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange.shade800,
                    side: BorderSide(color: Colors.orange.shade300),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
