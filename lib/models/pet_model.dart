import 'package:cloud_firestore/cloud_firestore.dart';

class PetModel {
  final String id;
  final String name;
  final String species;
  final String breed;
  final String ownerId;
  final int age;
  final double weight;
  final String? photoUrl;
  final DateTime? lastVisit;

  PetModel({
    required this.id,
    required this.name,
    required this.species,
    required this.breed,
    required this.ownerId,
    required this.age,
    required this.weight,
    this.photoUrl,
    this.lastVisit,
  });

  String get emoji {
    switch (species.toLowerCase()) {
      case 'dog':
        return '🐕';
      case 'cat':
        return '🐈';
      case 'bird':
        return '🦜';
      default:
        return '🐾';
    }
  }

  factory PetModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return PetModel(
      id: doc.id,
      name: d['name'] ?? '',
      species: d['species'] ?? '',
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
        'species': species,
        'breed': breed,
        'ownerId': ownerId,
        'age': age,
        'weight': weight,
        if (photoUrl != null) 'photoUrl': photoUrl,
      };
}
