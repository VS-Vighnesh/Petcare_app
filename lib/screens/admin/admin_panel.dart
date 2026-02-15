import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/vet_model.dart';
import '../../models/user_model.dart';
import '../auth/login_screen.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _fs = FirestoreService();
  final _slotCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _slotCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: Column(children: [
        // ── Header ─────────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
          decoration: const BoxDecoration(
            color: Color(0xFF2D9E8A),
            borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Admin Panel',
                      style: TextStyle(
                          color: Colors.white70, fontSize: 13)),
                  Text('PawCare',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: () => _handleLogout(context),
              ),
            ],
          ),
        ),

        // ── Tab Bar ────────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: const Color(0xFF2D9E8A),
                borderRadius: BorderRadius.circular(12),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey,
              dividerColor: Colors.transparent,
              isScrollable: false,
              labelStyle: const TextStyle(fontSize: 11),
              tabs: const [
                Tab(icon: Icon(Icons.medical_services, size: 20), text: 'Vets'),
                Tab(icon: Icon(Icons.people, size: 20), text: 'Users'),
                Tab(icon: Icon(Icons.access_time, size: 20), text: 'Slots'),
                Tab(icon: Icon(Icons.bar_chart, size: 20), text: 'Stats'),
              ],
            ),
          ),
        ),

        // ── Tab Content ────────────────────────────────────────────────────
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildVetsTab(),
              _buildUsersTab(),
              _buildSlotsTab(),
              _buildStatsTab(),
            ],
          ),
        ),
      ]),
    );
  }

  // FIXED: Separate logout handler to avoid async gap warning
  Future<void> _handleLogout(BuildContext context) async {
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
            child: const Text('Logout',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await context.read<AuthService>().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // VETS TAB
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildVetsTab() {
    return StreamBuilder<List<VetModel>>(
      stream: _fs.getAllVets(),
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final vets = snap.data!;
        if (vets.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.medical_services_outlined,
                    size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text('No vets registered yet',
                    style: TextStyle(
                        fontSize: 16, color: Colors.grey[600])),
                const SizedBox(height: 8),
                Text('Vets will appear here after registration',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey[500])),
              ],
            ),
          );
        }

        final activeVets = vets.where((v) => v.isActive).toList();
        final inactiveVets = vets.where((v) => !v.isActive).toList();

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            if (activeVets.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Active Veterinarians (${activeVets.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              ...activeVets.map((v) => _buildVetCard(v)),
            ],

            if (inactiveVets.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.cancel,
                        color: Colors.grey, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Inactive Veterinarians (${inactiveVets.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              ...inactiveVets.map((v) => _buildVetCard(v)),
            ],

            const SizedBox(height: 20),
          ],
        );
      },
    );
  }

  Widget _buildVetCard(VetModel v) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: CircleAvatar(
          radius: 28,
          // FIXED: Use Color.fromRGBO instead of withOpacity
          backgroundColor: v.isActive 
              ? const Color.fromRGBO(45, 158, 138, 0.2)
              : const Color.fromRGBO(158, 158, 158, 0.2),
          child: Icon(Icons.person,
              color: v.isActive ? const Color(0xFF2D9E8A) : Colors.grey, size: 28),
        ),
        title: Text(v.name,
            style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 16)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.medical_services,
                    size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(v.specialization,
                    style: const TextStyle(fontSize: 13)),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.email, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(v.email,
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // FIXED: Use activeTrackColor instead of activeColor
            Switch(
              value: v.isActive,
              activeTrackColor: Colors.green,
              onChanged: (value) => _handleVetStatusToggle(v, value),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: Colors.red),
              onPressed: () => _confirmDeleteVet(v),
            ),
          ],
        ),
      ),
    );
  }

  // FIXED: Separate handler to avoid async gap warnings
  Future<void> _handleVetStatusToggle(VetModel vet, bool value) async {
    await _fs.toggleVetStatus(vet.id, vet.isActive);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? '${vet.name} activated successfully!'
              : '${vet.name} deactivated',
        ),
        backgroundColor: value ? Colors.green : Colors.orange,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _confirmDeleteVet(VetModel vet) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Veterinarian'),
        content: Text(
            'Are you sure you want to delete ${vet.name}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _fs.deleteVet(vet.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${vet.name} deleted successfully'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // USERS TAB
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildUsersTab() {
    return StreamBuilder<List<UserModel>>(
      stream: _fs.getAllUsers(),
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snap.data!;
        if (users.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline,
                    size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text('No users found',
                    style: TextStyle(
                        fontSize: 16, color: Colors.grey[600])),
              ],
            ),
          );
        }

        final petOwners =
            users.where((u) => u.role == 'pet_owner').toList();
        final vets = users.where((u) => u.role == 'vet').toList();
        final admins = users.where((u) => u.role == 'admin').toList();

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            if (petOwners.isNotEmpty) ...[
              _buildUserSectionHeader(
                  '🐾 Pet Owners', petOwners.length, Colors.blue),
              ...petOwners.map((u) => _buildUserCard(u)),
              const SizedBox(height: 16),
            ],

            if (vets.isNotEmpty) ...[
              _buildUserSectionHeader(
                  '⚕️ Veterinarians', vets.length, Colors.green),
              ...vets.map((u) => _buildUserCard(u)),
              const SizedBox(height: 16),
            ],

            if (admins.isNotEmpty) ...[
              _buildUserSectionHeader(
                  '🛡️ Administrators', admins.length, Colors.orange),
              ...admins.map((u) => _buildUserCard(u)),
              const SizedBox(height: 16),
            ],
          ],
        );
      },
    );
  }

  Widget _buildUserSectionHeader(
      String title, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              // FIXED: Use Color.fromRGBO instead of withOpacity
              color: Color.fromRGBO(
                  color.red, color.green, color.blue, 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: Color.fromRGBO(
                      color.red, color.green, color.blue, 0.3)),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(UserModel user) {
    Color roleColor;
    IconData roleIcon;

    switch (user.role) {
      case 'vet':
        roleColor = Colors.green;
        roleIcon = Icons.medical_services;
        break;
      case 'admin':
        roleColor = Colors.orange;
        roleIcon = Icons.shield;
        break;
      default:
        roleColor = Colors.blue;
        roleIcon = Icons.pets;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
      elevation: 1,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          // FIXED: Use Color.fromRGBO
          backgroundColor: Color.fromRGBO(
              roleColor.red, roleColor.green, roleColor.blue, 0.2),
          child: Icon(roleIcon, color: roleColor, size: 24),
        ),
        title: Text(user.name,
            style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 15)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.email, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(user.email,
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.phone, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Text(user.phone,
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) {
            if (value == 'delete') {
              _confirmDeleteUser(user);
            } else if (value == 'info') {
              _showUserInfo(user);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'info',
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 18),
                  SizedBox(width: 8),
                  Text('View Details'),
                ],
              ),
            ),
            if (user.role != 'admin')
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline,
                        size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Delete User',
                        style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showUserInfo(UserModel user) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              user.role == 'vet'
                  ? Icons.medical_services
                  : user.role == 'admin'
                      ? Icons.shield
                      : Icons.pets,
              color: const Color(0xFF2D9E8A),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(user.name,
                  style: const TextStyle(fontSize: 18),
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Email', user.email, Icons.email),
            const SizedBox(height: 8),
            _infoRow('Phone', user.phone, Icons.phone),
            const SizedBox(height: 8),
            _infoRow(
                'Role',
                user.role == 'pet_owner'
                    ? 'Pet Owner'
                    : user.role == 'vet'
                        ? 'Veterinarian'
                        : 'Administrator',
                Icons.badge),
            const SizedBox(height: 8),
            _infoRow('User ID', user.uid, Icons.fingerprint),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500)),
              Text(value,
                  style: const TextStyle(fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteUser(UserModel user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text(
            'Are you sure you want to delete ${user.name}?\n\nThis will also delete:\n• All their pets\n• All their appointments\n• All related data\n\nThis action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _fs.deleteUser(user.uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${user.name} deleted successfully'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TIME SLOTS TAB
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildSlotsTab() {
    return StreamBuilder<List<String>>(
      stream: _fs.getTimeSlots(),
      builder: (ctx, snap) {
        final slots = snap.data ?? [];
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _slotCtrl,
                  decoration: const InputDecoration(
                      hintText: 'e.g. 5:00 PM'),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D9E8A),
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(14),
                ),
                onPressed: () {
                  if (_slotCtrl.text.isNotEmpty) {
                    _fs.addTimeSlot(_slotCtrl.text.trim());
                    _slotCtrl.clear();
                  }
                },
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ]),
            const SizedBox(height: 16),

            Expanded(
              child: slots.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.access_time,
                              size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('No time slots added yet',
                              style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600])),
                          const SizedBox(height: 8),
                          Text('Add time slots above',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500])),
                        ],
                      ),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 3.8,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: slots.length,
                      itemBuilder: (_, i) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.grey.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Row(children: [
                              const Icon(Icons.access_time,
                                  color: Color(0xFF2D9E8A),
                                  size: 16),
                              const SizedBox(width: 6),
                              Text(slots[i],
                                  style:
                                      const TextStyle(fontSize: 13)),
                            ]),
                            GestureDetector(
                              onTap: () =>
                                  _fs.removeTimeSlot(slots[i]),
                              child: const Icon(Icons.delete_outline,
                                  color: Colors.red, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ]),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // STATS TAB
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildStatsTab() {
    return FutureBuilder<Map<String, int>>(
      future: _fs.getPlatformStats(),
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final stats = snap.data!;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _statCard(
              'Total Users',
              '${stats['totalUsers'] ?? 0}',
              Icons.people,
              Colors.blue,
            ),
            _statCard(
              'Pet Owners',
              '${stats['petOwners'] ?? 0}',
              Icons.pets,
              Colors.green,
            ),
            _statCard(
              'Veterinarians',
              '${stats['vets'] ?? 0}',
              Icons.medical_services,
              Colors.orange,
            ),
            _statCard(
              'Active Vets',
              '${stats['activeVets'] ?? 0}',
              Icons.check_circle,
              Colors.teal,
            ),
            _statCard(
              'Total Pets',
              '${stats['totalPets'] ?? 0}',
              Icons.pets_outlined,
              Colors.purple,
            ),
            _statCard(
              'Total Appointments',
              '${stats['totalAppointments'] ?? 0}',
              Icons.calendar_today,
              Colors.pink,
            ),
            _statCard(
              'Upcoming Appointments',
              '${stats['upcomingAppointments'] ?? 0}',
              Icons.event_available,
              Colors.indigo,
            ),
          ],
        );
      },
    );
  }

  Widget _statCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                // FIXED: Use Color.fromRGBO
                color: Color.fromRGBO(
                    color.red, color.green, color.blue, 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D9E8A),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}