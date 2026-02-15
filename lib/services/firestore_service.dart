import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pet_model.dart';
import '../models/appointment_model.dart';
import '../models/vet_model.dart';
import '../models/vaccine_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // ════════════════════════════════════════════════════════════════════════════
  // PETS
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> addPet(PetModel pet) =>
      _db.collection('pets').add(pet.toMap());

  Stream<List<PetModel>> getPetsForOwner(String ownerId) => _db
      .collection('pets')
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map((s) => s.docs.map(PetModel.fromFirestore).toList());

  Future<List<PetModel>> getPetsForOwnerOnce(String ownerId) async {
    final s = await _db
        .collection('pets')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    return s.docs.map(PetModel.fromFirestore).toList();
  }

  // ════════════════════════════════════════════════════════════════════════════
  // APPOINTMENTS
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> bookAppointment(AppointmentModel apt) =>
      _db.collection('appointments').add(apt.toMap());

  Stream<List<AppointmentModel>> getUpcomingForOwner(String ownerId) =>
      _db
          .collection('appointments')
          .where('ownerId', isEqualTo: ownerId)
          .where('status', isEqualTo: 'upcoming')
          .orderBy('date')
          .snapshots()
          .map((s) =>
              s.docs.map(AppointmentModel.fromFirestore).toList());

  Stream<List<AppointmentModel>> getAppointmentsForVet(String vetId) =>
      _db
          .collection('appointments')
          .where('vetId', isEqualTo: vetId)
          .orderBy('date', descending: false)
          .snapshots()
          .map((s) =>
              s.docs.map(AppointmentModel.fromFirestore).toList());

  Stream<List<AppointmentModel>> getTodaysForVet(String vetId) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return _db
        .collection('appointments')
        .where('vetId', isEqualTo: vetId)
        .where('date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((s) =>
            s.docs.map(AppointmentModel.fromFirestore).toList());
  }

  Future<List<AppointmentModel>> getHistoryForOwner(
      String ownerId) async {
    final s = await _db
        .collection('appointments')
        .where('ownerId', isEqualTo: ownerId)
        .where('status', isEqualTo: 'completed')
        .orderBy('date', descending: true)
        .limit(50)
        .get();
    return s.docs.map(AppointmentModel.fromFirestore).toList();
  }

  // ════════════════════════════════════════════════════════════════════════════
  // VETS - ENHANCED with delete functionality
  // ════════════════════════════════════════════════════════════════════════════

  Stream<List<VetModel>> getAllVets() => _db
      .collection('vets')
      .snapshots()
      .map((s) => s.docs.map(VetModel.fromFirestore).toList());

  Stream<List<VetModel>> getActiveVets() => _db
      .collection('vets')
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map((s) => s.docs.map(VetModel.fromFirestore).toList());

  Future<List<VetModel>> getVetsOnce() async {
    final s = await _db
        .collection('vets')
        .where('isActive', isEqualTo: true)
        .get();
    return s.docs.map(VetModel.fromFirestore).toList();
  }

  Future<void> toggleVetStatus(String vetId, bool currentStatus) =>
      _db
          .collection('vets')
          .doc(vetId)
          .update({'isActive': !currentStatus});

  // NEW: Delete vet
  Future<void> deleteVet(String vetId) async {
    // Delete from vets collection
    await _db.collection('vets').doc(vetId).delete();
    
    // Also delete from users collection if exists
    try {
      await _db.collection('users').doc(vetId).delete();
    } catch (e) {
      // User doc might not exist, that's okay
      debugPrint('Note: User document not found for vet $vetId');
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // USERS - NEW! User management for admin
  // ════════════════════════════════════════════════════════════════════════════

  // Get all users - FIXED: Proper type conversion
  Stream<List<UserModel>> getAllUsers() => _db
      .collection('users')
      .snapshots()
      .map((s) => s.docs.map((doc) => UserModel.fromMap(doc.data())).toList());

  // Get users by role - FIXED: Proper type conversion
  Stream<List<UserModel>> getUsersByRole(String role) => _db
      .collection('users')
      .where('role', isEqualTo: role)
      .snapshots()
      .map((s) => s.docs.map((doc) => UserModel.fromMap(doc.data())).toList());

  // Delete user and all their data
  Future<void> deleteUser(String userId) async {
    try {
      // 1. Get user data first
      final userDoc = await _db.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        throw Exception('User not found');
      }
      
      final userData = UserModel.fromMap(userDoc.data()!);

      // 2. Delete based on role
      if (userData.role == 'pet_owner') {
        // Delete all pets owned by this user
        final petsSnap = await _db
            .collection('pets')
            .where('ownerId', isEqualTo: userId)
            .get();
        
        for (var petDoc in petsSnap.docs) {
          await petDoc.reference.delete();
        }

        // Delete all appointments as owner
        final appointmentsSnap = await _db
            .collection('appointments')
            .where('ownerId', isEqualTo: userId)
            .get();
        
        for (var aptDoc in appointmentsSnap.docs) {
          await aptDoc.reference.delete();
        }

        // Delete all vaccines
        final vaccinesSnap = await _db
            .collection('vaccines')
            .where('ownerId', isEqualTo: userId)
            .get();
        
        for (var vacDoc in vaccinesSnap.docs) {
          await vacDoc.reference.delete();
        }
      } else if (userData.role == 'vet') {
        // Delete from vets collection
        await _db.collection('vets').doc(userId).delete();
      }

      // 3. Delete user document
      await _db.collection('users').doc(userId).delete();
      
      debugPrint('User $userId deleted successfully');
    } catch (e) {
      debugPrint('Error deleting user: $e');
      rethrow;
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // PLATFORM STATS - NEW! For admin dashboard
  // ════════════════════════════════════════════════════════════════════════════

  Future<Map<String, int>> getPlatformStats() async {
    try {
      // Get all users
      final usersSnap = await _db.collection('users').get();
      final users = usersSnap.docs.map((d) => UserModel.fromMap(d.data())).toList();

      // Count by role
      final petOwners = users.where((u) => u.role == 'pet_owner').length;
      final vets = users.where((u) => u.role == 'vet').length;

      // Get active vets
      final activeVetsSnap = await _db
          .collection('vets')
          .where('isActive', isEqualTo: true)
          .get();

      // Get total pets
      final petsSnap = await _db.collection('pets').get();

      // Get appointments
      final appointmentsSnap = await _db.collection('appointments').get();
      final upcomingSnap = await _db
          .collection('appointments')
          .where('status', isEqualTo: 'upcoming')
          .get();

      return {
        'totalUsers': users.length,
        'petOwners': petOwners,
        'vets': vets,
        'activeVets': activeVetsSnap.docs.length,
        'totalPets': petsSnap.docs.length,
        'totalAppointments': appointmentsSnap.docs.length,
        'upcomingAppointments': upcomingSnap.docs.length,
      };
    } catch (e) {
      debugPrint('Error getting platform stats: $e');
      return {
        'totalUsers': 0,
        'petOwners': 0,
        'vets': 0,
        'activeVets': 0,
        'totalPets': 0,
        'totalAppointments': 0,
        'upcomingAppointments': 0,
      };
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // TIME SLOTS
  // ════════════════════════════════════════════════════════════════════════════

  Stream<List<String>> getTimeSlots() => _db
      .collection('timeSlots')
      .doc('global')
      .snapshots()
      .map((d) => List<String>.from(d.data()?['slots'] ?? []));

  Future<void> addTimeSlot(String slot) async {
    final doc =
        await _db.collection('timeSlots').doc('global').get();
    final slots =
        List<String>.from(doc.data()?['slots'] ?? []);
    if (!slots.contains(slot)) {
      slots.add(slot);
      await _db
          .collection('timeSlots')
          .doc('global')
          .set({'slots': slots});
    }
  }

  Future<void> removeTimeSlot(String slot) async {
    final doc =
        await _db.collection('timeSlots').doc('global').get();
    final slots =
        List<String>.from(doc.data()?['slots'] ?? []);
    slots.remove(slot);
    await _db
        .collection('timeSlots')
        .doc('global')
        .set({'slots': slots});
  }

  // ════════════════════════════════════════════════════════════════════════════
  // DIAGNOSES
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> addDiagnosis(Map<String, dynamic> data) =>
      _db.collection('diagnoses').add(data);

  // ════════════════════════════════════════════════════════════════════════════
  // PRESCRIPTIONS
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> addPrescription(Map<String, dynamic> data) =>
      _db.collection('prescriptions').add(data);

  // ════════════════════════════════════════════════════════════════════════════
  // VACCINES
  // ════════════════════════════════════════════════════════════════════════════

  Stream<List<VaccineModel>> getVaccinesForOwner(String ownerId) async* {
    // First get all pets for this owner
    final petsSnap = await _db
        .collection('pets')
        .where('ownerId', isEqualTo: ownerId)
        .get();

    // If no pets, return empty list
    if (petsSnap.docs.isEmpty) {
      yield [];
      return;
    }

    // Get pet IDs
    final petIds = petsSnap.docs.map((d) => d.id).toList();

    // Handle more than 10 pets (Firestore whereIn limit)
    if (petIds.length <= 10) {
      yield* _db
          .collection('vaccines')
          .where('petId', whereIn: petIds)
          .orderBy('dueDate')
          .snapshots()
          .map((s) =>
              s.docs.map(VaccineModel.fromFirestore).toList());
    } else {
      // For >10 pets, batch queries
      yield* _getVaccinesForManyPetsStream(petIds);
    }
  }

  Stream<List<VaccineModel>> _getVaccinesForManyPetsStream(List<String> petIds) async* {
    while (true) {
      final vaccines = await _getVaccinesForManyPets(petIds);
      yield vaccines;
      await Future.delayed(const Duration(seconds: 2)); // Poll every 2 seconds
    }
  }

  Future<List<VaccineModel>> _getVaccinesForManyPets(List<String> petIds) async {
    final List<VaccineModel> allVaccines = [];
    
    for (int i = 0; i < petIds.length; i += 10) {
      final batch = petIds.skip(i).take(10).toList();
      final snapshot = await _db
          .collection('vaccines')
          .where('petId', whereIn: batch)
          .get();
      allVaccines.addAll(
        snapshot.docs.map(VaccineModel.fromFirestore).toList()
      );
    }
    
    // Sort by due date
    allVaccines.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return allVaccines;
  }

  Future<void> addVaccine(Map<String, dynamic> data) =>
      _db.collection('vaccines').add(data);
}