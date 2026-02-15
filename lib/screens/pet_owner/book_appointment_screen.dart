import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/pet_model.dart';
import '../../models/vet_model.dart';
import '../../models/appointment_model.dart';

class BookAppointmentScreen extends StatefulWidget {
  final String userId;
  final String userName;
  const BookAppointmentScreen(
      {super.key, required this.userId, required this.userName});
  @override
  State<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState
    extends State<BookAppointmentScreen> {
  final _fs = FirestoreService();
  PetModel? _selPet;
  VetModel? _selVet;
  String? _visitType;
  String? _selSlot;
  DateTime? _selDate;
  bool _loading = false;
  List<PetModel> _pets = [];
  List<VetModel> _vets = [];

  @override
  void initState() {
    super.initState();
    _loadPets();
    _loadVets();
  }

  Future<void> _loadPets() async {
    try {
      final p = await _fs.getPetsForOwnerOnce(widget.userId);
      if (mounted) setState(() => _pets = p);
    } catch (e) {
      debugPrint('Error loading pets: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading pets: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _loadVets() async {
    try {
      final v = await _fs.getVetsOnce();
      if (mounted) setState(() => _vets = v);
    } catch (e) {
      debugPrint('Error loading vets: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading vets: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2D9E8A),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selDate = picked);
    }
  }

  Future<void> _confirm() async {
    if (_selPet == null ||
        _selVet == null ||
        _visitType == null ||
        _selSlot == null ||
        _selDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select all fields including date')));
      return;
    }
    setState(() => _loading = true);
    
    try {
      await _fs.bookAppointment(AppointmentModel(
        id: '',
        petId: _selPet!.id,
        petName: _selPet!.name,
        ownerId: widget.userId,
        ownerName: widget.userName,
        vetId: _selVet!.id,
        vetName: _selVet!.name,
        visitType: _visitType!,
        timeSlot: _selSlot!,
        date: _selDate!,
        status: 'upcoming',
      ));
      
      setState(() => _loading = false);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Appointment booked successfully! ✅')));
      Navigator.pop(context);
    } catch (e) {
      setState(() => _loading = false);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const Text('Book Appointment',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 20),

              // Select Pet
              _label('Select Pet'),
              DropdownButtonFormField<PetModel>(
                value: _selPet,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF2D9E8A), width: 2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF2D9E8A), width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
                hint: const Text('Choose your pet'),
                items: _pets.isEmpty
                    ? []
                    : _pets
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Row(children: [
                                Text(p.emoji),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(p.name, 
                                    overflow: TextOverflow.ellipsis),
                                ),
                              ]),
                            ))
                        .toList(),
                onChanged: (v) => setState(() => _selPet = v),
              ),
              const SizedBox(height: 16),

              // Select Vet - FIXED: Now has proper items!
              _label('Select Veterinarian'),
              DropdownButtonFormField<VetModel>(
                value: _selVet,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF2D9E8A), width: 2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF2D9E8A), width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
                hint: const Text('Choose a veterinarian'),
                items: _vets.isEmpty
                    ? []
                    : _vets
                        .map((v) => DropdownMenuItem(
                              value: v,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    v.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    v.specialization,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                onChanged: (v) => setState(() => _selVet = v),
              ),
              
              // Show loading indicator or empty state if no vets
              if (_vets.isEmpty && !_loading)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.orange.shade200,
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, 
                            color: Colors.orange, size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'No veterinarians available. Please contact admin.',
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Visit Type
              _label('Visit Type'),
              DropdownButtonFormField<String>(
                value: _visitType,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF2D9E8A), width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
                hint: const Text('Type of visit'),
                items: [
                  'General Checkup',
                  'Vaccination',
                  'Grooming',
                  'Emergency'
                ]
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(t),
                        ))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _visitType = v),
              ),
              const SizedBox(height: 16),

              // Date Picker
              _label('Select Date'),
              GestureDetector(
                onTap: _selectDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selDate == null
                            ? 'Choose appointment date'
                            : DateFormat('EEEE, MMM d, y')
                                .format(_selDate!),
                        style: TextStyle(
                          color: _selDate == null
                              ? Colors.grey
                              : Colors.black87,
                        ),
                      ),
                      const Icon(Icons.calendar_today,
                          color: Color(0xFF2D9E8A),
                          size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Time Slots
              _label('Available Time Slots'),
              StreamBuilder<List<String>>(
                stream: _fs.getTimeSlots(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  if (snap.hasError) {
                    return Text(
                      'Error loading time slots: ${snap.error}',
                      style: const TextStyle(color: Colors.red),
                    );
                  }
                  final slots = snap.data ?? [];
                  if (slots.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.orange),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No time slots available. Please contact admin.',
                              style: TextStyle(color: Colors.orange),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return GridView.builder(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 2.8,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: slots.length,
                    itemBuilder: (_, i) {
                      final selected = _selSlot == slots[i];
                      return GestureDetector(
                        onTap: () => setState(
                            () => _selSlot = slots[i]),
                        child: Container(
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFF2D9E8A)
                                : Colors.white,
                            borderRadius:
                                BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF2D9E8A)
                                  : Colors.grey.shade300,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(Icons.access_time,
                                  size: 14,
                                  color: selected
                                      ? Colors.white
                                      : Colors.grey),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  slots[i],
                                  style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : Colors.black87,
                                      fontSize: 12,
                                      fontWeight: selected 
                                          ? FontWeight.bold 
                                          : FontWeight.normal),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 24),

              // Confirm Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D9E8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(14)),
                  ),
                  onPressed: _loading ? null : _confirm,
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline),
                            SizedBox(width: 8),
                            Text('Confirm Booking',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style:
                const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14)),
      );
}