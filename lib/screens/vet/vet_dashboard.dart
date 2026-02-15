import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/appointment_model.dart';
import '../auth/login_screen.dart';
import 'add_diagnosis_screen.dart';
import 'write_prescription_screen.dart';

class VetDashboard extends StatefulWidget {
  final String vetId;
  final String vetName;
  const VetDashboard(
      {super.key, required this.vetId, required this.vetName});
  @override
  State<VetDashboard> createState() => _VetDashboardState();
}

class _VetDashboardState extends State<VetDashboard> {
  int _tab = 0;
  final _fs = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: _tab == 0
          ? _appointmentsPage()
          : _tab == 1
              ? _diagnosisHistoryPage()
              : _prescriptionsPage(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        selectedItemColor: const Color(0xFF2D9E8A),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today),
              label: 'Appointments'),
          BottomNavigationBarItem(
              icon: Icon(Icons.medical_services),
              label: 'Diagnosis'),
          BottomNavigationBarItem(
              icon: Icon(Icons.description),
              label: 'Prescriptions'),
        ],
      ),
    );
  }

  Widget _appointmentsPage() {
    return Column(children: [
      // Header
      Container(
        padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
        decoration: const BoxDecoration(
          color: Color(0xFF2D9E8A),
          borderRadius:
              BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              const Text('Welcome back',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 13)),
              Text(widget.vetName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
            ]),
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () async {
                await context.read<AuthService>().signOut();
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ),

      // Appointments List
      Expanded(
        child: StreamBuilder<List<AppointmentModel>>(
          stream: _fs.getAppointmentsForVet(widget.vetId),
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                  child: Text('Error: ${snap.error}'));
            }
            if (!snap.hasData || snap.data!.isEmpty) {
              return const Center(
                  child: Text('No appointments found 🎉'));
            }
            final apts = snap.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text("Your Appointments",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ...apts.map((apt) =>
                    _appointmentCard(ctx, apt)),
              ],
            );
          },
        ),
      ),
    ]);
  }

  Widget _diagnosisHistoryPage() {
    return const Center(
        child: Text('Diagnosis history coming soon'));
  }

  Widget _prescriptionsPage() {
    return const Center(
        child: Text('Prescriptions coming soon'));
  }

  Widget _appointmentCard(
      BuildContext ctx, AppointmentModel apt) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  const Text('🐕',
                      style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 10),
                  Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                    Text(apt.petName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    Row(children: [
                      const Icon(Icons.person_outline,
                          size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(apt.ownerName,
                          style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 13)),
                    ]),
                  ]),
                ]),
                Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.end,
                    children: [
                  Text(DateFormat('MMM d').format(apt.date),
                      style: const TextStyle(
                          color: Color(0xFF2D9E8A),
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                  Text(apt.timeSlot,
                      style: const TextStyle(
                          color: Color(0xFF2D9E8A),
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                  Text(apt.visitType,
                      style: const TextStyle(
                          color: Colors.grey, fontSize: 13)),
                ]),
              ],
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D9E8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.push(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => AddDiagnosisScreen(
                        vetId: widget.vetId,
                        petId: apt.petId,
                        petName: apt.petName,
                      ),
                    ),
                  ),
                  child: const Text('Add Diagnosis'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                        color: Color(0xFF2D9E8A)),
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.push(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => WritePrescriptionScreen(
                        vetId: widget.vetId,
                        petId: apt.petId,
                        petName: apt.petName,
                      ),
                    ),
                  ),
                  child: const Text('Prescribe',
                      style: TextStyle(
                          color: Color(0xFF2D9E8A))),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}