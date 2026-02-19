import 'package:cloud_firestore/cloud_firestore.dart';

class PetModel {
  final String id;
  final String name;
  final String breed;
  final String ownerId;
  final int age;
  final double weight;
  final String? photoUrl;
  final DateTime? lastVisit;

  PetModel({
    required this.id,
    required this.name,
    required this.breed,
    required this.ownerId,
    required this.age,
    required this.weight,
    this.photoUrl,
    this.lastVisit,
  });

  // Always cat
  String get species => 'Cat';
  String get emoji => '🐈';

  factory PetModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return PetModel(
      id: doc.id,
      name: d['name'] ?? '',
      breed: d['breed'] ?? '',
      ownerId: d['ownerId'] ?? '',
      age: d['age'] ?? 0,
      weight: (d['weight'] ?? 0).toDouble(),
      photoUrl: d['photoUrl'],
      lastVisit: (d['lastVisit'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'species': 'Cat',
        'breed': breed,
        'ownerId': ownerId,
        'age': age,
        'weight': weight,
        if (photoUrl != null) 'photoUrl': photoUrl,
      };
}