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
  // FIX: Removed all orderBy from compound where-queries.
  //      Firestore requires composite indexes for where+orderBy combinations.
  //      We sort in Dart instead — zero index needed, same result.
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> bookAppointment(AppointmentModel apt) =>
      _db.collection('appointments').add(apt.toMap());

  // Owner: upcoming appointments only
  Stream<List<AppointmentModel>> getUpcomingForOwner(String ownerId) => _db
      .collection('appointments')
      .where('ownerId', isEqualTo: ownerId)
      .where('status', isEqualTo: 'upcoming')
      .snapshots()
      .map((s) {
        final list = s.docs.map(AppointmentModel.fromFirestore).toList();
        list.sort((a, b) => a.date.compareTo(b.date));
        return list;
      });

  // Owner: active (upcoming + approved) — filter in Dart, no whereIn needed
  Stream<List<AppointmentModel>> getActiveAppointmentsForOwner(
          String ownerId) =>
      _db
          .collection('appointments')
          .where('ownerId', isEqualTo: ownerId)
          .snapshots()
          .map((s) {
            final list = s.docs
                .map(AppointmentModel.fromFirestore)
                .where(
                    (a) => a.status == 'upcoming' || a.status == 'approved')
                .toList();
            list.sort((a, b) => a.date.compareTo(b.date));
            return list;
          });

  // Vet: pending (upcoming) appointments
  Stream<List<AppointmentModel>> getAppointmentsForVet(String vetId) => _db
      .collection('appointments')
      .where('vetId', isEqualTo: vetId)
      .where('status', isEqualTo: 'upcoming')
      .snapshots()
      .map((s) {
        final list = s.docs.map(AppointmentModel.fromFirestore).toList();
        list.sort((a, b) => a.date.compareTo(b.date));
        return list;
      });

  // Vet: approved appointments
  Stream<List<AppointmentModel>> getApprovedAppointmentsForVet(
          String vetId) =>
      _db
          .collection('appointments')
          .where('vetId', isEqualTo: vetId)
          .where('status', isEqualTo: 'approved')
          .snapshots()
          .map((s) {
            final list = s.docs.map(AppointmentModel.fromFirestore).toList();
            list.sort((a, b) => a.date.compareTo(b.date));
            return list;
          });

  // Owner: visit history (completed) — no orderBy+limit in Firestore
  Future<List<AppointmentModel>> getHistoryForOwner(String ownerId) async {
    final s = await _db
        .collection('appointments')
        .where('ownerId', isEqualTo: ownerId)
        .where('status', isEqualTo: 'completed')
        .get();
    final list = s.docs.map(AppointmentModel.fromFirestore).toList();
    list.sort((a, b) => b.date.compareTo(a.date)); // newest first
    return list.take(50).toList();
  }

  // Approve / Reject
  Future<void> approveAppointment(String appointmentId) => _db
      .collection('appointments')
      .doc(appointmentId)
      .update({'status': 'approved'});

  Future<void> rejectAppointment(String appointmentId) => _db
      .collection('appointments')
      .doc(appointmentId)
      .update({'status': 'rejected'});

  // Reschedule — resets status to 'upcoming' so vet approves again
  Future<void> rescheduleAppointment(
      String appointmentId, DateTime newDate, String newTimeSlot) =>
      _db.collection('appointments').doc(appointmentId).update({
        'date': Timestamp.fromDate(newDate),
        'timeSlot': newTimeSlot,
        'status': 'upcoming', // back to pending so vet re-approves
      });

  // ════════════════════════════════════════════════════════════════════════════
  // VETS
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

  Future<void> toggleVetStatus(String vetId, bool currentStatus) => _db
      .collection('vets')
      .doc(vetId)
      .update({'isActive': !currentStatus});

  Future<void> deleteVet(String vetId) async {
    await _db.collection('vets').doc(vetId).delete();
    try {
      await _db.collection('users').doc(vetId).delete();
    } catch (e) {
      debugPrint('Note: User document not found for vet $vetId');
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // USERS
  // ════════════════════════════════════════════════════════════════════════════

  Stream<List<UserModel>> getAllUsers() => _db
      .collection('users')
      .snapshots()
      .map((s) =>
          s.docs.map((doc) => UserModel.fromMap(doc.data())).toList());

  Stream<List<UserModel>> getUsersByRole(String role) => _db
      .collection('users')
      .where('role', isEqualTo: role)
      .snapshots()
      .map((s) =>
          s.docs.map((doc) => UserModel.fromMap(doc.data())).toList());

  Future<void> deleteUser(String userId) async {
    try {
      final userDoc = await _db.collection('users').doc(userId).get();
      if (!userDoc.exists) throw Exception('User not found');
      final userData = UserModel.fromMap(userDoc.data()!);

      if (userData.role == 'pet_owner') {
        final petsSnap = await _db
            .collection('pets')
            .where('ownerId', isEqualTo: userId)
            .get();
        for (var d in petsSnap.docs) await d.reference.delete();

        final aptsSnap = await _db
            .collection('appointments')
            .where('ownerId', isEqualTo: userId)
            .get();
        for (var d in aptsSnap.docs) await d.reference.delete();

        final vacsSnap = await _db
            .collection('vaccines')
            .where('ownerId', isEqualTo: userId)
            .get();
        for (var d in vacsSnap.docs) await d.reference.delete();
      } else if (userData.role == 'vet') {
        await _db.collection('vets').doc(userId).delete();
      }

      await _db.collection('users').doc(userId).delete();
      debugPrint('User $userId deleted successfully');
    } catch (e) {
      debugPrint('Error deleting user: $e');
      rethrow;
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // PLATFORM STATS
  // ════════════════════════════════════════════════════════════════════════════

  Future<Map<String, int>> getPlatformStats() async {
    try {
      final usersSnap = await _db.collection('users').get();
      final users =
          usersSnap.docs.map((d) => UserModel.fromMap(d.data())).toList();
      final petOwners = users.where((u) => u.role == 'pet_owner').length;
      final vets = users.where((u) => u.role == 'vet').length;

      final activeVetsSnap = await _db
          .collection('vets')
          .where('isActive', isEqualTo: true)
          .get();
      final petsSnap = await _db.collection('pets').get();
      final appointmentsSnap = await _db.collection('appointments').get();

      // Count in Dart to avoid needing a single-field index on status
      final allApts = appointmentsSnap.docs
          .map((d) => d.data() as Map<String, dynamic>)
          .toList();
      final upcomingCount =
          allApts.where((d) => d['status'] == 'upcoming').length;

      return {
        'totalUsers': users.length,
        'petOwners': petOwners,
        'vets': vets,
        'activeVets': activeVetsSnap.docs.length,
        'totalPets': petsSnap.docs.length,
        'totalAppointments': appointmentsSnap.docs.length,
        'upcomingAppointments': upcomingCount,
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
    final doc = await _db.collection('timeSlots').doc('global').get();
    final slots = List<String>.from(doc.data()?['slots'] ?? []);
    if (!slots.contains(slot)) {
      slots.add(slot);
      await _db
          .collection('timeSlots')
          .doc('global')
          .set({'slots': slots});
    }
  }

  Future<void> removeTimeSlot(String slot) async {
    final doc = await _db.collection('timeSlots').doc('global').get();
    final slots = List<String>.from(doc.data()?['slots'] ?? []);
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
  // FIX 1: Query by ownerId directly — no petId join, no index needed
  // FIX 2: Removed orderBy — sort in Dart
  // ════════════════════════════════════════════════════════════════════════════

  Stream<List<VaccineModel>> getVaccinesForOwner(String ownerId) => _db
      .collection('vaccines')
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map((s) {
        final list = s.docs.map(VaccineModel.fromFirestore).toList();
        list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
        return list;
      });

  // Vet: recently sent vaccine alerts — no orderBy, sort in Dart
  Stream<List<VaccineModel>> getVaccinesSentByVet(String vetId) => _db
      .collection('vaccines')
      .where('sentBy', isEqualTo: vetId)
      .snapshots()
      .map((s) {
        final list = s.docs.map(VaccineModel.fromFirestore).toList();
        list.sort((a, b) => b.dueDate.compareTo(a.dueDate));
        return list.take(10).toList();
      });

  Future<void> addVaccine(Map<String, dynamic> data) =>
      _db.collection('vaccines').add(data);
}