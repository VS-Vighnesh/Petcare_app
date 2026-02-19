import 'package:cloud_firestore/cloud_firestore.dart';

class CatListingModel {
  final String id;
  final String sellerId;
  final String sellerName;
  final String catName;
  final String breed;
  final int age; // months
  final String gender; // 'Male' | 'Female'
  final String color;
  final String description;
  final double price;
  final String photoUrl;
  final bool isVaccinated;
  final bool isNeutered;
  final DateTime createdAt;
  final bool isAvailable;

  CatListingModel({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.catName,
    required this.breed,
    required this.age,
    required this.gender,
    required this.color,
    required this.description,
    required this.price,
    required this.photoUrl,
    required this.isVaccinated,
    required this.isNeutered,
    required this.createdAt,
    this.isAvailable = true,
  });

  factory CatListingModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CatListingModel(
      id: doc.id,
      sellerId: d['sellerId'] ?? '',
      sellerName: d['sellerName'] ?? '',
      catName: d['catName'] ?? '',
      breed: d['breed'] ?? '',
      age: d['age'] ?? 0,
      gender: d['gender'] ?? 'Male',
      color: d['color'] ?? '',
      description: d['description'] ?? '',
      price: (d['price'] ?? 0).toDouble(),
      photoUrl: d['photoUrl'] ?? '',
      isVaccinated: d['isVaccinated'] ?? false,
      isNeutered: d['isNeutered'] ?? false,
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      isAvailable: d['isAvailable'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'sellerId': sellerId,
        'sellerName': sellerName,
        'catName': catName,
        'breed': breed,
        'age': age,
        'gender': gender,
        'color': color,
        'description': description,
        'price': price,
        'photoUrl': photoUrl,
        'isVaccinated': isVaccinated,
        'isNeutered': isNeutered,
        'createdAt': FieldValue.serverTimestamp(),
        'isAvailable': isAvailable,
      };
}