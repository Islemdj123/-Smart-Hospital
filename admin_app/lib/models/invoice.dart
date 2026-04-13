import 'dart:convert';

class Invoice {
  final String id;
  final String patientId;
  final String patientName;
  final String? doctorId;
  final List<InvoiceItem> items;
  final double totalAmount;
  final String status; // 'paid', 'unpaid'
  final DateTime createdAt;
  final String? appointmentId; // Unified field for link
  final String? recordId;      // For backward compatibility
  final bool labPaid;
  final bool isConfirmed;

  Invoice({
    required this.id,
    required this.patientId,
    required this.patientName,
    this.doctorId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    this.appointmentId,
    this.recordId,
    this.labPaid = false,
    this.isConfirmed = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'patientId': patientId,
      'userId': patientId, // Added for query compatibility
      'patientName': patientName,
      'doctorId': doctorId,
      'items': jsonEncode(items.map((i) => i.toJson()).toList()),
      'totalAmount': totalAmount,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'appointmentId': appointmentId ?? recordId,
      'recordId': recordId ?? appointmentId,
      'labPaid': labPaid,
      'isConfirmed': isConfirmed,
      'type': 'invoice',
    };
  }

  factory Invoice.fromJson(Map<String, dynamic> json) {
    List<InvoiceItem> parsedItems = [];
    if (json['items'] != null) {
      if (json['items'] is String) {
        try {
          final decoded = jsonDecode(json['items']) as List;
          parsedItems = decoded.map((i) => InvoiceItem.fromJson(i)).toList();
        } catch (e) {
          print('Error decoding invoice items: $e');
        }
      } else if (json['items'] is List) {
        parsedItems = (json['items'] as List).map((i) => InvoiceItem.fromJson(i)).toList();
      }
    }

    final String? aptId = json['appointmentId'] ?? json['recordId'];

    return Invoice(
      id: json[r'$id'] ?? '',
      patientId: json['patientId'] ?? json['userId'] ?? '',
      patientName: json['patientName'] ?? '',
      doctorId: json['doctorId'],
      items: parsedItems,
      totalAmount: (json['totalAmount'] ?? 0.0).toDouble(),
      status: json['status'] ?? 'unpaid',
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : DateTime.now(),
      appointmentId: aptId,
      recordId: aptId,
      labPaid: json['labPaid'] ?? false,
      isConfirmed: json['isConfirmed'] ?? false,
    );
  }
}

class InvoiceItem {
  final String name;
  final double price;

  InvoiceItem({required this.name, required this.price});

  Map<String, dynamic> toJson() => {'name': name, 'price': price};

  factory InvoiceItem.fromJson(Map<String, dynamic> json) {
    return InvoiceItem(
      name: json['name'] ?? '',
      price: (json['price'] ?? 0.0).toDouble(),
    );
  }
}
