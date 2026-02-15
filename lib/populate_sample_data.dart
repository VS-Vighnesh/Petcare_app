import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';

/// This script populates your Firebase with sample data
/// Run with: flutter run lib/populate_sample_data.dart
/// 
/// This will create:
/// - 5 vets
/// - Time slots
/// - Sample vaccines
/// - Sample appointments

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const PopulateSampleDataApp());
}

class PopulateSampleDataApp extends StatelessWidget {
  const PopulateSampleDataApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Populate Sample Data',
      theme: ThemeData(
        primarySwatch: Colors.green,
      ),
      home: const PopulateDataScreen(),
    );
  }
}

class PopulateDataScreen extends StatefulWidget {
  const PopulateDataScreen({super.key});

  @override
  State<PopulateDataScreen> createState() => _PopulateDataScreenState();
}

class _PopulateDataScreenState extends State<PopulateDataScreen> {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final List<String> _logs = [];
  bool _isPopulating = false;

  void _log(String message) {
    setState(() {
      _logs.add(message);
    });
    print(message);
  }

  Future<void> _populateData() async {
    setState(() {
      _isPopulating = true;
      _logs.clear();
    });

    try {
      _log('🚀 Starting data population...');

      // Step 1: Add Time Slots
      await _addTimeSlots();

      // Step 2: Add Vets
      final vetIds = await _addVets();

      // Step 3: Create Sample Users and Pets
      final owners = await _createSampleOwners();

      // Step 4: Add Sample Vaccines
      await _addSampleVaccines(owners);

      // Step 5: Add Sample Appointments
      await _addSampleAppointments(owners, vetIds);

      _log('\n✅ ALL DONE! Sample data populated successfully!');
      _log('\n📝 You can now login with these accounts:');
      _log('   Email: rahul@test.com | Password: password123');
      _log('   Email: sneha@test.com | Password: password123');
      _log('   Email: amit@test.com | Password: password123');
      _log('   Email: pooja@test.com | Password: password123');
      _log('   Email: karan@test.com | Password: password123');

    } catch (e) {
      _log('❌ Error: $e');
    } finally {
      setState(() {
        _isPopulating = false;
      });
    }
  }

  Future<void> _addTimeSlots() async {
    _log('\n⏰ Adding time slots...');
    
    await _db.collection('timeSlots').doc('global').set({
      'slots': [
        '9:00 AM',
        '10:00 AM',
        '11:00 AM',
        '12:00 PM',
        '2:00 PM',
        '3:00 PM',
        '4:00 PM',
        '5:00 PM',
      ],
    });
    
    _log('✓ Added 8 time slots');
  }

  Future<List<String>> _addVets() async {
    _log('\n👨‍⚕️ Adding vets...');
    
    final vets = [
      {
        'name': 'Dr. Priya Sharma',
        'email': 'priya.sharma@pawcare.com',
        'specialization': 'General Practice',
        'isActive': true,
      },
      {
        'name': 'Dr. Rajesh Kumar',
        'email': 'rajesh.kumar@pawcare.com',
        'specialization': 'Surgery',
        'isActive': true,
      },
      {
        'name': 'Dr. Anjali Mehta',
        'email': 'anjali.mehta@pawcare.com',
        'specialization': 'Dermatology',
        'isActive': true,
      },
      {
        'name': 'Dr. Vikram Singh',
        'email': 'vikram.singh@pawcare.com',
        'specialization': 'Emergency Care',
        'isActive': true,
      },
      {
        'name': 'Dr. Kavita Desai',
        'email': 'kavita.desai@pawcare.com',
        'specialization': 'Dental Care',
        'isActive': true,
      },
    ];

    List<String> vetIds = [];
    for (var vet in vets) {
      final doc = await _db.collection('vets').add(vet);
      vetIds.add(doc.id);
      _log('✓ Added ${vet['name']}');
    }
    
    return vetIds;
  }

  Future<List<Map<String, dynamic>>> _createSampleOwners() async {
    _log('\n👥 Creating sample pet owners...');
    
    final owners = [
      {
        'name': 'Rahul Verma',
        'email': 'rahul@test.com',
        'phone': '+91 9876543210',
        'pets': [
          {'name': 'Bruno', 'species': 'Dog', 'breed': 'Golden Retriever', 'age': 3, 'weight': 30.0}
        ]
      },
      {
        'name': 'Sneha Patel',
        'email': 'sneha@test.com',
        'phone': '+91 9876543211',
        'pets': [
          {'name': 'Mittens', 'species': 'Cat', 'breed': 'Persian', 'age': 2, 'weight': 4.0}
        ]
      },
      {
        'name': 'Amit Joshi',
        'email': 'amit@test.com',
        'phone': '+91 9876543212',
        'pets': [
          {'name': 'Max', 'species': 'Dog', 'breed': 'Labrador', 'age': 5, 'weight': 35.0}
        ]
      },
      {
        'name': 'Pooja Reddy',
        'email': 'pooja@test.com',
        'phone': '+91 9876543213',
        'pets': [
          {'name': 'Whiskers', 'species': 'Cat', 'breed': 'Siamese', 'age': 1, 'weight': 3.0}
        ]
      },
      {
        'name': 'Karan Khanna',
        'email': 'karan@test.com',
        'phone': '+91 9876543214',
        'pets': [
          {'name': 'Rocky', 'species': 'Dog', 'breed': 'German Shepherd', 'age': 4, 'weight': 40.0}
        ]
      },
    ];

    List<Map<String, dynamic>> createdOwners = [];

    for (var owner in owners) {
      try {
        // Create Firebase Auth user
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: owner['email'] as String,
          password: 'password123',
        );

        final uid = userCredential.user!.uid;

        // Add user document
        await _db.collection('users').doc(uid).set({
          'uid': uid,
          'name': owner['name'],
          'email': owner['email'],
          'phone': owner['phone'],
          'role': 'pet_owner',
        });

        // Add pets
        List<String> petIds = [];
        for (var pet in owner['pets'] as List) {
          final petDoc = await _db.collection('pets').add({
            'name': pet['name'],
            'species': pet['species'],
            'breed': pet['breed'],
            'age': pet['age'],
            'weight': pet['weight'],
            'ownerId': uid,
          });
          petIds.add(petDoc.id);
        }

        createdOwners.add({
          'uid': uid,
          'name': owner['name'],
          'email': owner['email'],
          'petIds': petIds,
          'petNames': (owner['pets'] as List).map((p) => p['name']).toList(),
        });

        _log('✓ Created ${owner['name']} with ${petIds.length} pet(s)');
      } catch (e) {
        _log('⚠ ${owner['name']} might already exist, skipping...');
      }
    }

    // Sign out after creating users
    await _auth.signOut();
    
    return createdOwners;
  }

  Future<void> _addSampleVaccines(List<Map<String, dynamic>> owners) async {
    _log('\n💉 Adding sample vaccines...');
    
    for (var i = 0; i < owners.length && i < 3; i++) {
      final owner = owners[i];
      final petId = (owner['petIds'] as List<String>).first;
      final petName = (owner['petNames'] as List<String>).first;
      
      // Calculate due dates
      final now = DateTime.now();
      DateTime dueDate;
      if (i == 0) {
        dueDate = now.subtract(const Duration(days: 2)); // Overdue
      } else if (i == 1) {
        dueDate = now.add(const Duration(days: 5)); // Due soon
      } else {
        dueDate = now.add(const Duration(days: 30)); // Upcoming
      }

      await _db.collection('vaccines').add({
        'petId': petId,
        'petName': petName,
        'ownerId': owner['uid'],
        'vaccineName': i == 0 ? 'Rabies Vaccine' : i == 1 ? 'FVRCP Vaccine' : 'Distemper Vaccine',
        'dueDate': Timestamp.fromDate(dueDate),
      });
      
      _log('✓ Added vaccine for $petName');
    }
  }

  Future<void> _addSampleAppointments(List<Map<String, dynamic>> owners, List<String> vetIds) async {
    _log('\n📅 Adding sample appointments...');
    
    final now = DateTime.now();
    
    // Completed appointment
    if (owners.isNotEmpty) {
      final owner = owners[0];
      await _db.collection('appointments').add({
        'petId': (owner['petIds'] as List<String>).first,
        'petName': (owner['petNames'] as List<String>).first,
        'ownerId': owner['uid'],
        'ownerName': owner['name'],
        'vetId': vetIds[0],
        'vetName': 'Dr. Priya Sharma',
        'visitType': 'General Checkup',
        'timeSlot': '10:00 AM',
        'status': 'completed',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 7))),
      });
      _log('✓ Added completed appointment');
    }

    // Upcoming appointment
    if (owners.length > 1) {
      final owner = owners[1];
      await _db.collection('appointments').add({
        'petId': (owner['petIds'] as List<String>).first,
        'petName': (owner['petNames'] as List<String>).first,
        'ownerId': owner['uid'],
        'ownerName': owner['name'],
        'vetId': vetIds[1],
        'vetName': 'Dr. Rajesh Kumar',
        'visitType': 'Vaccination',
        'timeSlot': '2:00 PM',
        'status': 'upcoming',
        'date': Timestamp.fromDate(now.add(const Duration(days: 2))),
      });
      _log('✓ Added upcoming appointment');
    }

    // Another completed appointment
    if (owners.length > 2) {
      final owner = owners[2];
      await _db.collection('appointments').add({
        'petId': (owner['petIds'] as List<String>).first,
        'petName': (owner['petNames'] as List<String>).first,
        'ownerId': owner['uid'],
        'ownerName': owner['name'],
        'vetId': vetIds[2],
        'vetName': 'Dr. Anjali Mehta',
        'visitType': 'Grooming',
        'timeSlot': '11:00 AM',
        'status': 'completed',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 3))),
      });
      _log('✓ Added another completed appointment');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Populate Sample Data'),
        backgroundColor: const Color(0xFF2D9E8A),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'This will add sample data to your Firebase:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('• 5 Veterinarians'),
            const Text('• 5 Pet Owners (with login credentials)'),
            const Text('• 5 Pets'),
            const Text('• 8 Time Slots'),
            const Text('• 3 Vaccine Alerts'),
            const Text('• 3 Appointments'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isPopulating ? null : _populateData,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D9E8A),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isPopulating
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('POPULATE DATA', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 24),
            const Text(
              'Log Output:',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  itemCount: _logs.length,
                  itemBuilder: (context, index) {
                    return Text(
                      _logs[index],
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}