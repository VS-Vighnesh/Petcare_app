import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/pet_model.dart';
import '../../models/vet_model.dart';
import '../../models/appointment_model.dart';

class BookAppointmentScreen extends StatefulWidget {
  final String userId;
  final String userName;
  const BookAppointmentScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final _fs = FirestoreService();
  
  String? _selectedPetId;
  String? _selectedPetName;
  String? _selectedVetId;
  String? _selectedVetName;
  String? _visitType;
  String? _selectedSpecialization; // NEW: Filter by specialization
  DateTime? _selectedDate;
  String? _selectedTimeSlot;
  
  bool _loading = false;
  bool _dataLoading = true;
  List<PetModel> _pets = [];
  List<VetModel> _allVets = [];
  List<String> _timeSlots = [];

  // Get unique specializations
  List<String> get _specializations {
    return _allVets
        .map((v) => v.specialization)
        .toSet()
        .toList()
      ..sort();
  }

  // Get filtered vets by specialization
  List<VetModel> get _filteredVets {
    if (_selectedSpecialization == null) {
      return _allVets;
    }
    return _allVets
        .where((v) => v.specialization == _selectedSpecialization)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _dataLoading = true);
    
    try {
      // Load pets
      final pets = await _fs.getPetsForOwnerOnce(widget.userId);
      
      // Load ALL active vets
      final vets = await _fs.getVetsOnce();
      
      setState(() {
        _pets = pets;
        _allVets = vets;
        _timeSlots = [
          '9:00 AM',
          '9:30 AM',
          '10:00 AM',
          '10:30 AM',
          '11:00 AM',
          '11:30 AM',
          '12:00 PM',
          '12:30 PM',
          '1:00 PM',
          '1:30 PM',
          '2:00 PM',
          '2:30 PM',
          '3:00 PM',
          '3:30 PM',
          '4:00 PM',
          '4:30 PM',
          '5:00 PM',
        ];
        _dataLoading = false;
      });
    } catch (e) {
      setState(() => _dataLoading = false);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading data: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _bookAppointment() async {
    if (_selectedPetId == null ||
        _selectedVetId == null ||
        _visitType == null ||
        _selectedDate == null ||
        _selectedTimeSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final appointment = AppointmentModel(
        id: '',
        petId: _selectedPetId!,
        petName: _selectedPetName!,
        ownerId: widget.userId,
        ownerName: widget.userName,
        vetId: _selectedVetId!,
        vetName: _selectedVetName!,
        visitType: _visitType!,
        timeSlot: _selectedTimeSlot!,
        status: 'upcoming',
        date: _selectedDate!,
      );

      await _fs.bookAppointment(appointment);

      setState(() => _loading = false);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment booked successfully! 🎉'),
          backgroundColor: Color(0xFF2D9E8A),
        ),
      );

      // Reset form
      setState(() {
        _selectedPetId = null;
        _selectedPetName = null;
        _selectedVetId = null;
        _selectedVetName = null;
        _visitType = null;
        _selectedSpecialization = null;
        _selectedDate = null;
        _selectedTimeSlot = null;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2D9E8A),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFF2D9E8A),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    'Book Appointment',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Form
            Expanded(
              child: _dataLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Select Pet
                          const Text(
                            'Select Pet',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          
                          _pets.isEmpty
                              ? Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.orange.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        color: Colors.orange.shade700,
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Text(
                                          'Please add a pet first to book an appointment',
                                          style: TextStyle(fontSize: 14),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : DropdownButtonFormField<String>(
                                  value: _selectedPetId,
                                  decoration: InputDecoration(
                                    hintText: 'Choose your pet',
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.pets,
                                      color: Color(0xFF2D9E8A),
                                    ),
                                  ),
                                  items: _pets.map((pet) {
                                    return DropdownMenuItem(
                                      value: pet.id,
                                      child: Text('${pet.emoji} ${pet.name} (${pet.species})'),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    final pet = _pets.firstWhere((p) => p.id == value);
                                    setState(() {
                                      _selectedPetId = value;
                                      _selectedPetName = pet.name;
                                    });
                                  },
                                ),

                          const SizedBox(height: 20),

                          // NEW: Filter by Specialization
                          const Text(
                            'Filter by Specialization',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _selectedSpecialization,
                            decoration: InputDecoration(
                              hintText: 'All Specializations',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              prefixIcon: const Icon(
                                Icons.filter_list,
                                color: Color(0xFF2D9E8A),
                              ),
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('All Specializations'),
                              ),
                              ..._specializations.map((spec) {
                                return DropdownMenuItem(
                                  value: spec,
                                  child: Text(spec),
                                );
                              }),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _selectedSpecialization = value;
                                // Reset selected vet when filter changes
                                _selectedVetId = null;
                                _selectedVetName = null;
                              });
                            },
                          ),

                          const SizedBox(height: 20),

                          // Select Veterinarian
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Select Veterinarian',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              if (_selectedSpecialization != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2D9E8A).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${_filteredVets.length} found',
                                    style: const TextStyle(
                                      color: Color(0xFF2D9E8A),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          
                          // Show vet cards
                          _filteredVets.isEmpty
                              ? Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.red.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.warning_amber,
                                        color: Colors.red.shade700,
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Text(
                                          'No veterinarians available for this specialization.',
                                          style: TextStyle(fontSize: 14),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  children: _filteredVets.map((vet) {
                                    final isSelected = _selectedVetId == vet.id;
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedVetId = vet.id;
                                          _selectedVetName = vet.name;
                                        });
                                      },
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 12),
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFF2D9E8A).withOpacity(0.1)
                                              : Colors.white,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: isSelected
                                                ? const Color(0xFF2D9E8A)
                                                : Colors.grey.shade300,
                                            width: isSelected ? 2 : 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 28,
                                              backgroundColor:
                                                  const Color(0xFF2D9E8A).withOpacity(0.2),
                                              child: const Icon(
                                                Icons.person,
                                                color: Color(0xFF2D9E8A),
                                                size: 28,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Dr. ${vet.name}',
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 16,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Row(
                                                    children: [
                                                      const Icon(
                                                        Icons.medical_services,
                                                        size: 14,
                                                        color: Colors.grey,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Expanded(
                                                        child: Text(
                                                          vet.specialization,
                                                          style: const TextStyle(
                                                            color: Colors.grey,
                                                            fontSize: 13,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (isSelected)
                                              const Icon(
                                                Icons.check_circle,
                                                color: Color(0xFF2D9E8A),
                                                size: 28,
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),

                          const SizedBox(height: 20),

                          // Visit Type
                          const Text(
                            'Visit Type',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _visitType,
                            decoration: InputDecoration(
                              hintText: 'Type of visit',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              prefixIcon: const Icon(
                                Icons.medical_information,
                                color: Color(0xFF2D9E8A),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'General Checkup',
                                child: Text('General Checkup'),
                              ),
                              DropdownMenuItem(
                                value: 'Vaccination',
                                child: Text('Vaccination'),
                              ),
                              DropdownMenuItem(
                                value: 'Surgery',
                                child: Text('Surgery'),
                              ),
                              DropdownMenuItem(
                                value: 'Dental Care',
                                child: Text('Dental Care'),
                              ),
                              DropdownMenuItem(
                                value: 'Grooming',
                                child: Text('Grooming'),
                              ),
                              DropdownMenuItem(
                                value: 'Emergency',
                                child: Text('Emergency'),
                              ),
                              DropdownMenuItem(
                                value: 'Follow-up',
                                child: Text('Follow-up'),
                              ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _visitType = value;
                              });
                            },
                          ),

                          const SizedBox(height: 20),

                          // Select Date
                          const Text(
                            'Select Date',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: _selectDate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today,
                                    color: Color(0xFF2D9E8A),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    _selectedDate == null
                                        ? 'Choose appointment date'
                                        : DateFormat('MMMM d, y').format(_selectedDate!),
                                    style: TextStyle(
                                      color: _selectedDate == null
                                          ? Colors.grey
                                          : Colors.black,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Available Time Slots
                          const Text(
                            'Available Time Slots',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _timeSlots.map((slot) {
                              final isSelected = _selectedTimeSlot == slot;
                              return InkWell(
                                onTap: () {
                                  setState(() {
                                    _selectedTimeSlot = slot;
                                  });
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF2D9E8A)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF2D9E8A)
                                          : Colors.grey.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.access_time,
                                        size: 16,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        slot,
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.black87,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 32),

                          // Book Button
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2D9E8A),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 2,
                              ),
                              onPressed: (_loading || _pets.isEmpty || _filteredVets.isEmpty) 
                                  ? null 
                                  : _bookAppointment,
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
                                        Text(
                                          'Book Appointment',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}