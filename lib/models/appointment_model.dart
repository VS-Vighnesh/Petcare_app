import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentModel {
  final String id;
  final String petId;
  final String petName;
  final String ownerId;
  final String ownerName;
  final String vetId;
  final String vetName;
  final String visitType;
  final String timeSlot;
  final String status; // 'upcoming' | 'completed' | 'cancelled'
  final DateTime date;

  AppointmentModel({
    required this.id,
    required this.petId,
    required this.petName,
    required this.ownerId,
    required this.ownerName,
    required this.vetId,
    required this.vetName,
    required this.visitType,
    required this.timeSlot,
    this.status = 'upcoming',
    required this.date,
  });

  factory AppointmentModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AppointmentModel(
      id: doc.id,
      petId: d['petId'] ?? '',
      petName: d['petName'] ?? '',
      ownerId: d['ownerId'] ?? '',
      ownerName: d['ownerName'] ?? '',
      vetId: d['vetId'] ?? '',
      vetName: d['vetName'] ?? '',
      visitType: d['visitType'] ?? '',
      timeSlot: d['timeSlot'] ?? '',
      status: d['status'] ?? 'upcoming',
      date: (d['date'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'petId': petId,
    'petName': petName,
    'ownerId': ownerId,
    'ownerName': ownerName,
    'vetId': vetId,
    'vetName': vetName,
    'visitType': visitType,
    'timeSlot': timeSlot,
    'status': status,
    'date': Timestamp.fromDate(date),
  };
}
