import 'package:cloud_firestore/cloud_firestore.dart';

class DiagnosisModel {
  final String id;
  final String petId;
  final String vetId;
  final String condition;
  final String details;
  final String severity; // 'Mild' | 'Moderate' | 'Severe'
  final DateTime date;

  DiagnosisModel({
    required this.id,
    required this.petId,
    required this.vetId,
    required this.condition,
    required this.details,
    required this.severity,
    required this.date,
  });

  factory DiagnosisModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return DiagnosisModel(
      id: doc.id,
      petId: d['petId'] ?? '',
      vetId: d['vetId'] ?? '',
      condition: d['condition'] ?? '',
      details: d['details'] ?? '',
      severity: d['severity'] ?? 'Mild',
      date: (d['date'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'petId': petId,
        'vetId': vetId,
        'condition': condition,
        'details': details,
        'severity': severity,
        'date': FieldValue.serverTimestamp(),
      };
}
