  import 'package:cloud_firestore/cloud_firestore.dart';

  class VaccineModel {
    final String id;
    final String petId;
    final String petName;
    final String ownerId;
    final String vaccineName;
    final DateTime dueDate;

    VaccineModel({
      required this.id,
      required this.petId,
      required this.petName,
      required this.ownerId,
      required this.vaccineName,
      required this.dueDate,
    });

    bool get isOverdue => dueDate.isBefore(DateTime.now());

    bool get isDueSoon =>
        !isOverdue && dueDate.difference(DateTime.now()).inDays <= 14;

    factory VaccineModel.fromFirestore(DocumentSnapshot doc) {
      final d = doc.data() as Map<String, dynamic>;
      return VaccineModel(
        id: doc.id,
        petId: d['petId'] ?? '',
        petName: d['petName'] ?? '',
        ownerId: d['ownerId'] ?? '',
        vaccineName: d['vaccineName'] ?? '',
        dueDate: (d['dueDate'] as Timestamp).toDate(),
      );
    }

    Map<String, dynamic> toMap() => {
          'petId': petId,
          'petName': petName,
          'ownerId': ownerId,
          'vaccineName': vaccineName,
          'dueDate': Timestamp.fromDate(dueDate),
        };
  }
