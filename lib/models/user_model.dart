class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role; // 'pet_owner' | 'vet' | 'admin'

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
  });

  factory UserModel.fromMap(Map<String, dynamic> d) => UserModel(
        uid: d['uid'] ?? '',
        name: d['name'] ?? '',
        email: d['email'] ?? '',
        phone: d['phone'] ?? '',
        role: d['role'] ?? 'pet_owner',
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
      };
}
