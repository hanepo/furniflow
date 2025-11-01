import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String id;
  final String customerName;
  final String description; // <-- NEW FIELD
  final String status;
  final String? shippingAddress;
  final String? contactNumber;
  final DateTime createdAt;
  final DateTime? shippedAt;

  OrderModel({
    required this.id,
    required this.customerName,
    required this.description, // <-- NEW FIELD
    required this.status,
    this.shippingAddress,
    this.contactNumber,
    required this.createdAt,
    this.shippedAt,
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      customerName: data['customerName'] ?? 'No Name',
      description: data['description'] ?? 'No Description', // <-- NEW FIELD
      status: data['status'] ?? 'in-production',
      shippingAddress: data['shippingAddress'],
      contactNumber: data['contactNumber'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      shippedAt: data['shippedAt'] != null
          ? (data['shippedAt'] as Timestamp).toDate()
          : null,
    );
  }
}
