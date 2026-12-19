import 'package:cloud_firestore/cloud_firestore.dart';

class Opportunity {
  const Opportunity({
    required this.id,
    required this.title,
    required this.companyName,
    required this.description,
    required this.type,
    required this.ownerId,
    required this.status,
    this.location = '',
    this.createdAt,
  });

  final String id;
  final String title;
  final String companyName;
  final String description;
  final String type;
  final String ownerId;
  final String status;
  final String location;
  final DateTime? createdAt;

  factory Opportunity.fromMap(String id, Map<String, dynamic> data) =>
      Opportunity(
        id: id,
        title: data['title'] as String? ?? '',
        companyName: data['companyName'] as String? ?? '',
        description: data['description'] as String? ?? '',
        type: data['type'] as String? ?? 'job',
        ownerId: data['ownerId'] as String? ?? '',
        status: data['status'] as String? ?? 'pending',
        location: data['location'] as String? ?? '',
        createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      );
}
