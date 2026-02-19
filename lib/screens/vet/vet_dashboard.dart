import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/appointment_model.dart';
import '../../models/pet_model.dart';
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
      body: IndexedStack(
        index: _tab,
        children: [
          _AppointmentsPage(vetId: widget.vetId, vetName: widget.vetName, fs: _fs),
          _VetVaccineAlertPage(vetId: widget.vetId, vetName: widget.vetName, fs: _fs),
          _VetProfilePage(vetId: widget.vetId, vetName: widget.vetName),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        selectedItemColor: const Color(0xFF2D9E8A),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today),
              label: 'Appointments'),
          BottomNavigationBarItem(
              icon: Icon(Icons.vaccines),
              label: 'Vaccine Alert'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// APPOINTMENTS PAGE
// ════════════════════════════════════════════════════════════════════

class _AppointmentsPage extends StatefulWidget {
  final String vetId;
  final String vetName;
  final FirestoreService fs;
  const _AppointmentsPage({required this.vetId, required this.vetName, required this.fs});

  @override
  State<_AppointmentsPage> createState() => _AppointmentsPageState();
}

class _AppointmentsPageState extends State<_AppointmentsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Header
      Container(
        padding: const EdgeInsets.fromLTRB(20, 50, 20, 0),
        decoration: const BoxDecoration(
          color: Color(0xFF2D9E8A),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: Column(children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Welcome back',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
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
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            tabs: const [
              Tab(text: 'Pending'),
              Tab(text: 'Approved'),
            ],
          ),
        ]),
      ),

      // Tab content
      Expanded(
        child: TabBarView(
          controller: _tabController,
          children: [
            _AppointmentsList(
              vetId: widget.vetId,
              fs: widget.fs,
              status: 'upcoming',
              showActions: true,
            ),
            _AppointmentsList(
              vetId: widget.vetId,
              fs: widget.fs,
              status: 'approved',
              showActions: false,
            ),
          ],
        ),
      ),
    ]);
  }
}

class _AppointmentsList extends StatelessWidget {
  final String vetId;
  final FirestoreService fs;
  final String status;
  final bool showActions;

  const _AppointmentsList({
    required this.vetId,
    required this.fs,
    required this.status,
    required this.showActions,
  });

  Future<void> _approveAppointment(BuildContext context, String appointmentId) async {
    try {
      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(appointmentId)
          .update({'status': 'approved'});
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment approved! ✅'),
          backgroundColor: Color(0xFF2D9E8A),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _rejectAppointment(BuildContext context, String appointmentId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Appointment'),
        content: const Text('Are you sure you want to reject this appointment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(appointmentId)
          .update({'status': 'rejected'});
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment rejected'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // FIX: No orderBy — sort in Dart to avoid composite index requirement
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('vetId', isEqualTo: vetId)
          .where('status', isEqualTo: status)
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        final rawDocs = snap.data?.docs ?? [];
        final docs = List.from(rawDocs)
          ..sort((a, b) {
            final aTs = (a.data() as Map<String, dynamic>)['date'] as Timestamp?;
            final bTs = (b.data() as Map<String, dynamic>)['date'] as Timestamp?;
            if (aTs == null || bTs == null) return 0;
            return aTs.compareTo(bTs);
          });
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  status == 'upcoming' ? Icons.pending_actions : Icons.event_available,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  status == 'upcoming'
                      ? 'No pending appointments'
                      : 'No approved appointments',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final apt = AppointmentModel.fromFirestore(doc as QueryDocumentSnapshot<Object?>);
            return _VetAppointmentCard(
              apt: apt,
              docId: doc.id,
              showActions: showActions,
              onApprove: () => _approveAppointment(context, doc.id),
              onReject: () => _rejectAppointment(context, doc.id),
              onDiagnosis: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddDiagnosisScreen(
                    vetId: vetId,
                    petId: apt.petId,
                    petName: apt.petName,
                  ),
                ),
              ),
              onPrescribe: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WritePrescriptionScreen(
                    vetId: vetId,
                    petId: apt.petId,
                    petName: apt.petName,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _VetAppointmentCard extends StatelessWidget {
  final AppointmentModel apt;
  final String docId;
  final bool showActions;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onDiagnosis;
  final VoidCallback onPrescribe;

  const _VetAppointmentCard({
    required this.apt,
    required this.docId,
    required this.showActions,
    required this.onApprove,
    required this.onReject,
    required this.onDiagnosis,
    required this.onPrescribe,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  const Text('🐈', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(apt.petName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Row(children: [
                      const Icon(Icons.person_outline, size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(apt.ownerName,
                          style: const TextStyle(color: Colors.grey, fontSize: 13)),
                    ]),
                  ]),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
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
                      style: const TextStyle(color: Colors.grey, fontSize: 13)),
                ]),
              ],
            ),
            const SizedBox(height: 12),

            if (showActions) ...[
              // Pending → Approve / Reject
              Row(children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D9E8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onApprove,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Approve'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onReject,
                    icon: const Icon(Icons.cancel_outlined, size: 18, color: Colors.red),
                    label: const Text('Reject',
                        style: TextStyle(color: Colors.red)),
                  ),
                ),
              ]),
            ] else ...[
              // Approved → Add Diagnosis / Prescribe
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D9E8A).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.check_circle, size: 14, color: Color(0xFF2D9E8A)),
                  SizedBox(width: 4),
                  Text('Approved',
                      style: TextStyle(
                          color: Color(0xFF2D9E8A),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D9E8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onDiagnosis,
                    child: const Text('Add Diagnosis'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF2D9E8A)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onPrescribe,
                    child: const Text('Prescribe',
                        style: TextStyle(color: Color(0xFF2D9E8A))),
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// VET VACCINE ALERT PAGE
// ════════════════════════════════════════════════════════════════════

class _VetVaccineAlertPage extends StatefulWidget {
  final String vetId;
  final String vetName;
  final FirestoreService fs;
  const _VetVaccineAlertPage(
      {required this.vetId, required this.vetName, required this.fs});

  @override
  State<_VetVaccineAlertPage> createState() => _VetVaccineAlertPageState();
}

class _VetVaccineAlertPageState extends State<_VetVaccineAlertPage> {
  // For sending a new vaccine alert
  String? _selectedPetId;
  String? _selectedPetName;
  String? _selectedOwnerId;
  final _vaccineNameCtrl = TextEditingController();
  DateTime? _dueDate;
  bool _sendingAlert = false;

  // Pets from vet's appointment history
  List<Map<String, dynamic>> _patientPets = [];
  bool _loadingPets = true;

  @override
  void initState() {
    super.initState();
    _loadPatientPets();
  }

  @override
  void dispose() {
    _vaccineNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPatientPets() async {
    setState(() => _loadingPets = true);
    try {
      // Get all unique pets from this vet's appointments
      final snap = await FirebaseFirestore.instance
          .collection('appointments')
          .where('vetId', isEqualTo: widget.vetId)
          .get();

      final Map<String, Map<String, dynamic>> uniquePets = {};
      for (final doc in snap.docs) {
        final data = doc.data();
        final petId = data['petId'] as String? ?? '';
        if (petId.isNotEmpty && !uniquePets.containsKey(petId)) {
          uniquePets[petId] = {
            'petId': petId,
            'petName': data['petName'] ?? 'Unknown',
            'ownerId': data['ownerId'] ?? '',
            'ownerName': data['ownerName'] ?? '',
          };
        }
      }

      setState(() {
        _patientPets = uniquePets.values.toList();
        _loadingPets = false;
      });
    } catch (e) {
      setState(() => _loadingPets = false);
    }
  }

  Future<void> _sendVaccineAlert() async {
    if (_selectedPetId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient')));
      return;
    }
    if (_vaccineNameCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter vaccine name')));
      return;
    }
    if (_dueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a due date')));
      return;
    }

    setState(() => _sendingAlert = true);
    try {
      await FirebaseFirestore.instance.collection('vaccines').add({
        'petId': _selectedPetId,
        'petName': _selectedPetName,
        'ownerId': _selectedOwnerId,
        'vaccineName': _vaccineNameCtrl.text.trim(),
        'dueDate': Timestamp.fromDate(_dueDate!),
        'sentBy': widget.vetId,
        'sentByName': widget.vetName,
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _sendingAlert = false;
        _selectedPetId = null;
        _selectedPetName = null;
        _selectedOwnerId = null;
        _vaccineNameCtrl.clear();
        _dueDate = null;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vaccine alert sent to pet owner! 💉'),
          backgroundColor: Color(0xFF2D9E8A),
        ),
      );
    } catch (e) {
      setState(() => _sendingAlert = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF2D9E8A)),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Header
      Container(
        padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
        decoration: const BoxDecoration(
          color: Color(0xFF2D9E8A),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Vaccine Alerts',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            SizedBox(height: 2),
            Text('Send reminders to pet owners',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.vaccines, color: Colors.white, size: 24),
          ),
        ]),
      ),

      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Send Alert Card
            Container(
              padding: const EdgeInsets.all(20),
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
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Send Vaccine Alert',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Select a patient who visited you',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                const SizedBox(height: 20),

                // Patient selector
                const Text('Select Patient',
                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 8),
                _loadingPets
                    ? const Center(child: CircularProgressIndicator())
                    : _patientPets.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'No patients found. Patients appear after appointments.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : DropdownButtonFormField<String>(
                            value: _selectedPetId,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: const Color(0xFFF5F0E8),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              hintText: 'Choose a patient',
                            ),
                            items: _patientPets
                                .map((p) => DropdownMenuItem<String>(
                                      value: p['petId'] as String,
                                      child: Text(
                                          '${p['petName']} (${p['ownerName']})'),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              final pet = _patientPets
                                  .firstWhere((p) => p['petId'] == val);
                              setState(() {
                                _selectedPetId = val;
                                _selectedPetName = pet['petName'] as String;
                                _selectedOwnerId = pet['ownerId'] as String;
                              });
                            },
                          ),

                const SizedBox(height: 16),

                // Vaccine name
                const Text('Vaccine Name',
                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _vaccineNameCtrl,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFF5F0E8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    hintText: 'e.g. Rabies, Parvovirus',
                    prefixIcon:
                        const Icon(Icons.vaccines, color: Color(0xFF2D9E8A)),
                  ),
                ),

                const SizedBox(height: 16),

                // Due date
                const Text('Due Date',
                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F0E8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(children: [
                      const Icon(Icons.calendar_today,
                          color: Color(0xFF2D9E8A), size: 20),
                      const SizedBox(width: 12),
                      Text(
                        _dueDate != null
                            ? DateFormat('MMM d, yyyy').format(_dueDate!)
                            : 'Select due date',
                        style: TextStyle(
                          color: _dueDate != null
                              ? Colors.black87
                              : Colors.grey,
                          fontSize: 15,
                        ),
                      ),
                    ]),
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D9E8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _sendingAlert ? null : _sendVaccineAlert,
                    icon: _sendingAlert
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.send),
                    label: Text(
                        _sendingAlert ? 'Sending...' : 'Send Alert',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 24),

            // Recent alerts sent by this vet
            const Text('Recently Sent Alerts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            StreamBuilder<QuerySnapshot>(
              // FIX: No orderBy/limit in Firestore — sort in Dart to avoid composite index
              stream: FirebaseFirestore.instance
                  .collection('vaccines')
                  .where('sentBy', isEqualTo: widget.vetId)
                  .snapshots(),
              builder: (ctx, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                // Sort by dueDate descending, take 10
                final rawDocs = snap.data!.docs;
                final docs = List.from(rawDocs)
                  ..sort((a, b) {
                    final aTs = (a.data() as Map<String, dynamic>)['dueDate'] as Timestamp?;
                    final bTs = (b.data() as Map<String, dynamic>)['dueDate'] as Timestamp?;
                    if (aTs == null || bTs == null) return 0;
                    return bTs.compareTo(aTs);
                  });
                final limitedDocs = docs.take(10).toList();
                if (limitedDocs.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text('No alerts sent yet',
                          style: TextStyle(color: Colors.grey)),
                    ),
                  );
                }
                return Column(
                  children: limitedDocs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final dueDate = (data['dueDate'] as Timestamp?)?.toDate();
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2D9E8A).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.vaccines,
                                  color: Color(0xFF2D9E8A), size: 20),
                            ),
                            const SizedBox(width: 12),
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(data['petName'] ?? 'Unknown',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14)),
                              Text(data['vaccineName'] ?? '',
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 13)),
                            ]),
                          ]),
                          Text(
                            dueDate != null
                                ? DateFormat('MMM d, y').format(dueDate)
                                : '—',
                            style: const TextStyle(
                                color: Color(0xFF2D9E8A),
                                fontWeight: FontWeight.w600,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ]),
        ),
      ),
    ]);
  }
}

// ════════════════════════════════════════════════════════════════════
// VET PROFILE PAGE
// ════════════════════════════════════════════════════════════════════

class _VetProfilePage extends StatefulWidget {
  final String vetId;
  final String vetName;
  const _VetProfilePage({required this.vetId, required this.vetName});

  @override
  State<_VetProfilePage> createState() => _VetProfilePageState();
}

class _VetProfilePageState extends State<_VetProfilePage> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  String? _specialization;
  bool _loading = true;
  bool _saving = false;
  Map<String, dynamic> _userData = {};

  final List<String> _specializations = [
    'General Practice',
    'Surgery',
    'Dermatology',
    'Emergency Care',
    'Dental Care',
    'Cardiology',
    'Neurology',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.vetId)
          .get();
      final vetDoc = await FirebaseFirestore.instance
          .collection('vets')
          .doc(widget.vetId)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data()!;
        _nameCtrl.text = data['name'] ?? '';
        _phoneCtrl.text = data['phone'] ?? '';
        _userData = data;
      }
      if (vetDoc.exists) {
        final data = vetDoc.data()!;
        _bioCtrl.text = data['bio'] ?? '';
        final spec = data['specialization'] as String?;
        if (spec != null && _specializations.contains(spec)) {
          _specialization = spec;
        } else if (spec != null) {
          _specialization = 'General Practice';
        }
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
    setState(() => _loading = false);
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty')));
      return;
    }
    setState(() => _saving = true);
    try {
      // Update users collection
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.vetId)
          .update({
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
      });

      // Update vets collection
      await FirebaseFirestore.instance
          .collection('vets')
          .doc(widget.vetId)
          .update({
        'name': _nameCtrl.text.trim(),
        'specialization': _specialization ?? 'General Practice',
        'bio': _bioCtrl.text.trim(),
      });

      setState(() => _saving = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully! ✅'),
          backgroundColor: Color(0xFF2D9E8A),
        ),
      );
    } catch (e) {
      setState(() => _saving = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _logout() async {
    await context.read<AuthService>().signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Header
      Container(
        padding: const EdgeInsets.fromLTRB(20, 50, 20, 30),
        decoration: const BoxDecoration(
          color: Color(0xFF2D9E8A),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: Column(children: [
          // Avatar
          CircleAvatar(
            radius: 42,
            backgroundColor: Colors.white,
            child: Text(
              _nameCtrl.text.isNotEmpty
                  ? _nameCtrl.text[0].toUpperCase()
                  : widget.vetName[0].toUpperCase(),
              style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D9E8A)),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.vetName,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('Veterinarian',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
          ),
        ]),
      ),

      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('Edit Profile',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),

                  // Name
                  _label('Full Name'),
                  TextField(
                    controller: _nameCtrl,
                    decoration: _inputDecoration('Dr. John Doe',
                        Icons.person_outline),
                  ),
                  const SizedBox(height: 14),

                  // Phone
                  _label('Phone Number'),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration('+91 9876543210',
                        Icons.phone_outlined),
                  ),
                  const SizedBox(height: 14),

                  // Email (read-only)
                  _label('Email'),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(children: [
                      Icon(Icons.email_outlined,
                          color: Colors.grey.shade500, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        _userData['email'] ?? '—',
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 15),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),

                  // Specialization
                  _label('Specialization'),
                  DropdownButtonFormField<String>(
                    value: _specialization,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFF2D9E8A), width: 2),
                      ),
                    ),
                    hint: const Text('Select specialization'),
                    items: _specializations
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) => setState(() => _specialization = v),
                  ),
                  const SizedBox(height: 14),

                  // Bio
                  _label('Bio / About'),
                  TextField(
                    controller: _bioCtrl,
                    maxLines: 4,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      hintText: 'Tell pet owners about yourself...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFF2D9E8A), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2D9E8A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _saving ? null : _saveProfile,
                      icon: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.save_outlined),
                      label: Text(
                          _saving ? 'Saving...' : 'Save Changes',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _logout,
                      icon: const Icon(Icons.logout, color: Colors.red),
                      label: const Text('Logout',
                          style: TextStyle(
                              color: Colors.red,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ]),
              ),
      ),
    ]);
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 14)),
      );

  InputDecoration _inputDecoration(String hint, IconData icon) =>
      InputDecoration(
        filled: true,
        fillColor: Colors.white,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF2D9E8A)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2D9E8A), width: 2),
        ),
      );
}