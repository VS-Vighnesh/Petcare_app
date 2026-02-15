import 'package:cloud_firestore/cloud_firestore.dart';

class VetModel {
  final String id;
  final String name;
  final String specialization;
  final String email;
  final bool isActive;

  VetModel({
    required this.id,
    required this.name,
    required this.specialization,
    required this.email,
    this.isActive = true,
  });

  factory VetModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return VetModel(
      id: doc.id,
      name: d['name'] ?? '',
      specialization: d['specialization'] ?? 'General Practice',
      email: d['email'] ?? '',
      isActive: d['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'specialization': specialization,
        'email': email,
        'isActive': isActive,
      };
}
