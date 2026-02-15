import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/appointment_model.dart';
import '../../models/pet_model.dart';
import '../auth/login_screen.dart';
import 'book_appointment_screen.dart';
import 'my_pets_screen.dart';
import 'vaccine_alerts_screen.dart';
import 'visit_history_screen.dart';
import 'add_pet_screen.dart';
import 'view_prescriptions_screen.dart';

class OwnerDashboard extends StatefulWidget {
  final String userId;
  final String userName;
  const OwnerDashboard({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  int _currentTab = 0;
  final _fs = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F0EE),
      body: _currentTab == 0
          ? _buildHomePage()
          : _currentTab == 1
              ? MyPetsScreen(userId: widget.userId)
              : _currentTab == 2
                  ? BookAppointmentScreen(
                      userId: widget.userId,
                      userName: widget.userName,
                    )
                  : _currentTab == 3
                      ? VisitHistoryScreen(ownerId: widget.userId)
                      : VaccineAlertsScreen(ownerId: widget.userId),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTab,
        onTap: (index) => setState(() => _currentTab = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF2D9E8A),
        unselectedItemColor: Colors.grey,
        selectedFontSize: 12,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.pets), label: 'Pets'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month), label: 'Book'),
          BottomNavigationBarItem(
              icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(
              icon: Icon(Icons.notifications), label: 'Alerts'),
        ],
      ),
    );
  }

  Widget _buildHomePage() {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              decoration: const BoxDecoration(
                color: Color(0xFF2D9E8A),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Welcome back! 👋',
                          style: TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(widget.userName,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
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

            const SizedBox(height: 20),

            // Quick Actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Quick Actions',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: _quickActionCard(
                        icon: Icons.calendar_today,
                        label: 'Book Appointment',
                        color: const Color(0xFF2D9E8A),
                        onTap: () => setState(() => _currentTab = 2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quickActionCard(
                        icon: Icons.pets,
                        label: 'Add Pet',
                        color: const Color(0xFFF5A623),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                AddPetScreen(userId: widget.userId),
                          ),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: _quickActionCard(
                        icon: Icons.vaccines,
                        label: 'Vaccine Alerts',
                        color: const Color(0xFFE05252),
                        onTap: () => setState(() => _currentTab = 4),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quickActionCard(
                        icon: Icons.medication,
                        label: 'Prescriptions',
                        color: const Color(0xFF6B5B95),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ViewPrescriptionsScreen(ownerId: widget.userId),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // My Pets Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('My Pets',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () => setState(() => _currentTab = 1),
                    child: const Text('View All'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            StreamBuilder<List<PetModel>>(
              stream: _fs.getPetsForOwner(widget.userId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final pets = snapshot.data!;

                if (pets.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(Icons.pets, size: 64, color: Colors.grey),
                          const SizedBox(height: 12),
                          const Text('No pets yet',
                              style: TextStyle(
                                  fontSize: 16, color: Colors.grey)),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    AddPetScreen(userId: widget.userId),
                              ),
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Add Your First Pet'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return SizedBox(
                  height: 140,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: pets.length,
                    itemBuilder: (context, index) => _petCard(pets[index]),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // ── Upcoming Appointments (FIXED: shows both upcoming & approved) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Upcoming Appointments',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () => setState(() => _currentTab = 3),
                    child: const Text('View All'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // FIXED: Uses service method that filters in Dart — no composite index needed
            StreamBuilder<List<AppointmentModel>>(
              stream: _fs.getActiveAppointmentsForOwner(widget.userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Text('Error: ${snapshot.error}',
                          style: const TextStyle(color: Colors.grey)),
                    ),
                  );
                }

                final appointments = snapshot.data ?? [];

                if (appointments.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Column(children: [
                        const Icon(Icons.calendar_today,
                            size: 64, color: Colors.grey),
                        const SizedBox(height: 12),
                        const Text('No upcoming appointments',
                            style: TextStyle(
                                fontSize: 16, color: Colors.grey)),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: () =>
                              setState(() => _currentTab = 2),
                          icon: const Icon(Icons.add),
                          label: const Text('Book Appointment'),
                        ),
                      ]),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount:
                      appointments.length > 3 ? 3 : appointments.length,
                  itemBuilder: (context, index) =>
                      _appointmentCard(appointments[index]),
                );
              },
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _quickActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding:
            const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _petCard(PetModel pet) {
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (pet.photoUrl != null)
          CircleAvatar(
            radius: 32,
            backgroundImage: NetworkImage(pet.photoUrl!),
            backgroundColor: Colors.grey.shade200,
          )
        else
          CircleAvatar(
            radius: 32,
            backgroundColor: const Color(0xFF2D9E8A).withOpacity(0.1),
            child: Text(pet.emoji, style: const TextStyle(fontSize: 32)),
          ),
        const SizedBox(height: 8),
        Text(pet.name,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        Text(pet.species,
            style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ]),
    );
  }

  Widget _appointmentCard(AppointmentModel apt) {
    final bool isApproved = apt.status == 'approved';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (isApproved
                      ? const Color(0xFF2D9E8A)
                      : Colors.orange)
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isApproved ? Icons.check_circle : Icons.pending_actions,
              color: isApproved
                  ? const Color(0xFF2D9E8A)
                  : Colors.orange,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(apt.petName,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 2),
              Text('${apt.visitType} • Dr. ${apt.vetName}',
                  style: const TextStyle(
                      color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (isApproved
                          ? const Color(0xFF2D9E8A)
                          : Colors.orange)
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isApproved ? '✅ Confirmed' : '⏳ Pending Approval',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isApproved
                          ? const Color(0xFF2D9E8A)
                          : Colors.orange),
                ),
              ),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(DateFormat('MMM d').format(apt.date),
                style: const TextStyle(
                    color: Color(0xFF2D9E8A),
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
            Text(apt.timeSlot,
                style: const TextStyle(
                    color: Color(0xFF2D9E8A), fontSize: 12)),
          ]),
        ]),
      ),
    );
  }
}