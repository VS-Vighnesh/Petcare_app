import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/pet_model.dart';
import '../../models/vaccine_model.dart';
import '../auth/login_screen.dart';
import 'my_pets_screen.dart';
import 'add_pet_screen.dart';
import 'book_appointment_screen.dart';
import 'vaccine_alerts_screen.dart';
import 'visit_history_screen.dart';

class OwnerDashboard extends StatefulWidget {
  final String userId;
  final String userName;
  const OwnerDashboard(
      {super.key, required this.userId, required this.userName});
  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  int _tab = 0;
  final _fs = FirestoreService();

  // FIXED: Handle back button to prevent black screen
  Future<bool> _onWillPop() async {
    if (_tab != 0) {
      // If not on home tab, go to home tab
      setState(() => _tab = 0);
      return false; // Don't exit app
    }
    // If on home tab, show exit confirmation
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit App'),
        content: const Text('Do you want to exit PawCare?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    return shouldExit ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomePage(),
      MyPetsScreen(userId: widget.userId),
      BookAppointmentScreen(
          userId: widget.userId, userName: widget.userName),
      VisitHistoryScreen(ownerId: widget.userId),
      VaccineAlertsScreen(ownerId: widget.userId),
    ];

    // FIXED: Wrap in WillPopScope to handle back button
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: pages[_tab],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          selectedItemColor: const Color(0xFF2D9E8A),
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home),
                label: 'Home'),
            BottomNavigationBarItem(
                icon: Icon(Icons.pets_outlined),
                activeIcon: Icon(Icons.pets),
                label: 'Pets'),
            BottomNavigationBarItem(
                icon: Icon(Icons.calendar_today_outlined),
                activeIcon: Icon(Icons.calendar_today),
                label: 'Book'),
            BottomNavigationBarItem(
                icon: Icon(Icons.history),
                label: 'History'),
            BottomNavigationBarItem(
                icon: Icon(Icons.notifications_outlined),
                activeIcon: Icon(Icons.notifications),
                label: 'Alerts'),
          ],
        ),
      ),
    );
  }

  Widget _buildHomePage() {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: Column(children: [
        // ── Header ─────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
          decoration: const BoxDecoration(
            color: Color(0xFF2D9E8A),
            borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('$greeting \u{1F44B}',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 14)),
                  Text(widget.userName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold)),
                ]),
                Row(children: [
                  Stack(children: [
                    IconButton(
                      icon: const Icon(Icons.notifications,
                          color: Colors.white),
                      onPressed: () =>
                          setState(() => _tab = 4),
                    ),
                    // Badge showing number of alerts
                    StreamBuilder<List<VaccineModel>>(
                      stream: _fs.getVaccinesForOwner(widget.userId),
                      builder: (ctx, snap) {
                        final count = snap.data?.length ?? 0;
                        if (count == 0) return const SizedBox.shrink();
                        return Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: const BoxDecoration(
                              color: Colors.orange,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text('$count',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10)),
                            ),
                          ),
                        );
                      },
                    ),
                  ]),
                  IconButton(
                    icon: const Icon(Icons.logout,
                        color: Colors.white),
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Logout'),
                          content: const Text('Are you sure you want to logout?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('Logout'),
                            ),
                          ],
                        ),
                      );
                      
                      if (confirm == true) {
                        await context.read<AuthService>().signOut();
                        if (!mounted) return;
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                          (route) => false,
                        );
                      }
                    },
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 14),
            // Quick action buttons
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => setState(() => _tab = 1),
                  icon: const Icon(Icons.pets, size: 18),
                  label: const Text('My Pets'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => setState(() => _tab = 2),
                  icon: const Icon(Icons.calendar_today,
                      size: 18),
                  label: const Text('Book Visit'),
                ),
              ),
            ]),
          ]),
        ),

        // ── Body ───────────────────────────────────────────────────────
        Expanded(
          child: StreamBuilder<List<PetModel>>(
            stream: _fs.getPetsForOwner(widget.userId),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(
                    child: Text('Error: ${snap.error}'));
              }
              final pets = snap.data ?? [];
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── My Pets Section ────────────────────────────
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('My Pets',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600)),
                        if (pets.isNotEmpty)
                          TextButton(
                            onPressed: () =>
                                setState(() => _tab = 1),
                            child: const Text('View All',
                                style: TextStyle(
                                    color: Color(0xFF2D9E8A))),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 120,
                      child: pets.isEmpty
                          ? _addPetCard(ctx)
                          : ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                ...pets.map(_petCard),
                                _addPetCard(ctx),
                              ],
                            ),
                    ),
                    const SizedBox(height: 20),

                    // ── Upcoming Appointment ───────────────────────
                    const Text('Today\'s Appointment',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(16),
                        ),
                        child: const Center(
                            child: Text(
                                'No upcoming appointments'))),
                    const SizedBox(height: 20),

                    // ── Vaccine Alerts ──────────────────────────────
                    StreamBuilder<List<VaccineModel>>(
                      stream: _fs.getVaccinesForOwner(
                          widget.userId),
                      builder: (ctx2, vacSnap) {
                        if (vacSnap.connectionState == ConnectionState.waiting) {
                          return const SizedBox.shrink();
                        }
                        if (vacSnap.hasError) {
                          return const SizedBox.shrink();
                        }
                        final vacs = vacSnap.data ?? [];
                        if (vacs.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment
                                      .spaceBetween,
                              children: [
                                const Text('Vaccine Alerts',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight:
                                            FontWeight.w600)),
                                TextButton(
                                  onPressed: () => setState(
                                      () => _tab = 4),
                                  child: const Text('See All',
                                      style: TextStyle(
                                          color: Color(
                                              0xFF2D9E8A))),
                                ),
                              ],
                            ),
                            ...vacs.take(2).map((v) =>
                                Container(
                                  margin: const EdgeInsets.only(
                                      bottom: 8),
                                  padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12),
                                  decoration: BoxDecoration(
                                    color:
                                        const Color(0xFFFFF3E0),
                                    borderRadius:
                                        BorderRadius.circular(
                                            12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment
                                            .spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment
                                                .start,
                                        children: [
                                          Text(v.petName,
                                              style: const TextStyle(
                                                  fontWeight:
                                                      FontWeight
                                                          .w600)),
                                          Row(children: [
                                            const Icon(
                                                Icons.vaccines,
                                                size: 12,
                                                color:
                                                    Colors.grey),
                                            const SizedBox(
                                                width: 4),
                                            Text(
                                                v.vaccineName,
                                                style: const TextStyle(
                                                    color: Colors
                                                        .grey,
                                                    fontSize:
                                                        13)),
                                          ]),
                                        ],
                                      ),
                                      Row(children: [
                                        Text(
                                          DateFormat('MMM d, y')
                                              .format(v.dueDate),
                                          style: TextStyle(
                                              color: v.isDueSoon ||
                                                      v.isOverdue
                                                  ? Colors.orange
                                                  : const Color(
                                                      0xFF2D9E8A),
                                              fontWeight:
                                                  FontWeight.w600,
                                              fontSize: 13),
                                        ),
                                        const Icon(
                                            Icons.chevron_right,
                                            color: Colors.orange,
                                            size: 18),
                                      ]),
                                    ],
                                  ),
                                )),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _petCard(PetModel p) => Container(
        width: 110,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          p.photoUrl != null && p.photoUrl!.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    p.photoUrl!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Text(p.emoji, style: const TextStyle(fontSize: 28));
                    },
                  ),
                )
              : Text(p.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 4),
          Text(p.name,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13),
              overflow: TextOverflow.ellipsis),
          Text(p.breed,
              style: const TextStyle(
                  color: Colors.grey, fontSize: 11),
              overflow: TextOverflow.ellipsis),
          Text('${p.age} yrs',
              style: const TextStyle(
                  color: Colors.grey, fontSize: 11)),
        ]),
      );

  Widget _addPetCard(BuildContext ctx) => GestureDetector(
        onTap: () => Navigator.push(
          ctx,
          MaterialPageRoute(
              builder: (_) => AddPetScreen(userId: widget.userId)),
        ),
        child: Container(
          width: 110,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: Colors.grey.shade300,
                style: BorderStyle.solid),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, color: Color(0xFF2D9E8A), size: 28),
              SizedBox(height: 4),
              Text('Add Pet',
                  style: TextStyle(
                      color: Color(0xFF2D9E8A), fontSize: 12)),
            ],
          ),
        ),
      );
}