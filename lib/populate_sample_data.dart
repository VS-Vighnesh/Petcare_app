import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';

/// Populates your Firebase with sample data for Paw Friend.
/// Run with: flutter run lib/populate_sample_data.dart
///
/// Creates:
/// - 5 vets (cat specialists)
/// - Time slots
/// - 5 cat owners with cats
/// - Sample vaccine alerts
/// - Sample appointments
/// - Sample cat marketplace listings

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
      theme: ThemeData(primarySwatch: Colors.green),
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
    setState(() => _logs.add(message));
    debugPrint(message);
  }

  Future<void> _populateData() async {
    setState(() {
      _isPopulating = true;
      _logs.clear();
    });

    try {
      _log('🚀 Starting Paw Friend data population...');

      await _addTimeSlots();
      final vetIds = await _addVets();
      final owners = await _createSampleOwners();
      await _addSampleVaccines(owners);
      await _addSampleAppointments(owners, vetIds);
      await _addSampleListings(owners);

      _log('\n✅ ALL DONE! Sample data populated successfully!');
      _log('\n📝 Login accounts:');
      _log('   rahul@test.com  | password123');
      _log('   sneha@test.com  | password123');
      _log('   amit@test.com   | password123');
      _log('   pooja@test.com  | password123');
      _log('   karan@test.com  | password123');
    } catch (e) {
      _log('❌ Error: $e');
    } finally {
      setState(() => _isPopulating = false);
    }
  }

  Future<void> _addTimeSlots() async {
    _log('\n⏰ Adding time slots...');
    await _db.collection('timeSlots').doc('global').set({
      'slots': [
        '9:00 AM', '10:00 AM', '11:00 AM', '12:00 PM',
        '2:00 PM', '3:00 PM', '4:00 PM', '5:00 PM',
      ],
    });
    _log('✓ Added 8 time slots');
  }

  Future<List<String>> _addVets() async {
    _log('\n👨‍⚕️ Adding cat-specialist vets...');
    final vets = [
      {
        'name': 'Dr. Priya Sharma',
        'email': 'priya.sharma@pawfriend.com',
        'specialization': 'General Practice',
        'isActive': true,
      },
      {
        'name': 'Dr. Rajesh Kumar',
        'email': 'rajesh.kumar@pawfriend.com',
        'specialization': 'Surgery',
        'isActive': true,
      },
      {
        'name': 'Dr. Anjali Mehta',
        'email': 'anjali.mehta@pawfriend.com',
        'specialization': 'Dermatology',
        'isActive': true,
      },
      {
        'name': 'Dr. Vikram Singh',
        'email': 'vikram.singh@pawfriend.com',
        'specialization': 'Emergency Care',
        'isActive': true,
      },
      {
        'name': 'Dr. Kavita Desai',
        'email': 'kavita.desai@pawfriend.com',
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
    _log('\n👥 Creating sample cat owners...');

    // All cats now — species hardcoded to Cat
    final owners = [
      {
        'name': 'Rahul Verma',
        'email': 'rahul@test.com',
        'phone': '+91 9876543210',
        'cats': [
          {
            'name': 'Luna',
            'breed': 'Persian',
            'age': 2,
            'weight': 4.0,
          }
        ],
      },
      {
        'name': 'Sneha Patel',
        'email': 'sneha@test.com',
        'phone': '+91 9876543211',
        'cats': [
          {
            'name': 'Mittens',
            'breed': 'Siamese',
            'age': 3,
            'weight': 3.5,
          }
        ],
      },
      {
        'name': 'Amit Joshi',
        'email': 'amit@test.com',
        'phone': '+91 9876543212',
        'cats': [
          {
            'name': 'Shadow',
            'breed': 'Maine Coon',
            'age': 5,
            'weight': 6.0,
          }
        ],
      },
      {
        'name': 'Pooja Reddy',
        'email': 'pooja@test.com',
        'phone': '+91 9876543213',
        'cats': [
          {
            'name': 'Whiskers',
            'breed': 'Bengal',
            'age': 1,
            'weight': 3.0,
          }
        ],
      },
      {
        'name': 'Karan Khanna',
        'email': 'karan@test.com',
        'phone': '+91 9876543214',
        'cats': [
          {
            'name': 'Mochi',
            'breed': 'Scottish Fold',
            'age': 4,
            'weight': 4.5,
          }
        ],
      },
    ];

    List<Map<String, dynamic>> createdOwners = [];

    for (var owner in owners) {
      try {
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: owner['email'] as String,
          password: 'password123',
        );
        final uid = userCredential.user!.uid;

        await _db.collection('users').doc(uid).set({
          'uid': uid,
          'name': owner['name'],
          'email': owner['email'],
          'phone': owner['phone'],
          'role': 'pet_owner',
        });

        List<String> catIds = [];
        for (var cat in owner['cats'] as List) {
          final catDoc = await _db.collection('pets').add({
            'name': cat['name'],
            'species': 'Cat', // always Cat
            'breed': cat['breed'],
            'age': cat['age'],
            'weight': cat['weight'],
            'ownerId': uid,
          });
          catIds.add(catDoc.id);
        }

        createdOwners.add({
          'uid': uid,
          'name': owner['name'],
          'email': owner['email'],
          'petIds': catIds,
          'petNames':
              (owner['cats'] as List).map((c) => c['name']).toList(),
        });

        _log('✓ Created ${owner['name']} with ${catIds.length} cat(s)');
      } catch (e) {
        _log('⚠ ${owner['name']} may already exist, skipping...');
      }
    }

    await _auth.signOut();
    return createdOwners;
  }

  Future<void> _addSampleVaccines(
      List<Map<String, dynamic>> owners) async {
    _log('\n💉 Adding sample vaccine alerts...');
    final now = DateTime.now();

    for (var i = 0; i < owners.length && i < 3; i++) {
      final owner = owners[i];
      final petId = (owner['petIds'] as List<String>).first;
      final petName = (owner['petNames'] as List<String>).first;

      DateTime dueDate;
      String vaccineName;
      if (i == 0) {
        dueDate = now.subtract(const Duration(days: 2)); // Overdue
        vaccineName = 'FVRCP Vaccine';
      } else if (i == 1) {
        dueDate = now.add(const Duration(days: 5)); // Due soon
        vaccineName = 'Rabies Vaccine';
      } else {
        dueDate = now.add(const Duration(days: 30)); // Upcoming
        vaccineName = 'FeLV Vaccine';
      }

      await _db.collection('vaccines').add({
        'petId': petId,
        'petName': petName,
        'ownerId': owner['uid'],
        'vaccineName': vaccineName,
        'dueDate': Timestamp.fromDate(dueDate),
      });
      _log('✓ Added $vaccineName for $petName');
    }
  }

  Future<void> _addSampleAppointments(List<Map<String, dynamic>> owners,
      List<String> vetIds) async {
    _log('\n📅 Adding sample appointments...');
    final now = DateTime.now();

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

  Future<void> _addSampleListings(
      List<Map<String, dynamic>> owners) async {
    _log('\n🐈 Adding sample cat marketplace listings...');
    final now = DateTime.now();

    final sampleListings = [
      {
        'catName': 'Bella',
        'breed': 'Persian',
        'age': 3,
        'gender': 'Female',
        'color': 'White',
        'description':
            'Sweet, calm Persian girl. Loves cuddles and sunbathing. Fully vaccinated.',
        'price': 8000.0,
        'isVaccinated': true,
        'isNeutered': true,
      },
      {
        'catName': 'Leo',
        'breed': 'Bengal',
        'age': 6,
        'gender': 'Male',
        'color': 'Brown Spotted Tabby',
        'description':
            'Playful Bengal boy with stunning markings. Very active and intelligent.',
        'price': 15000.0,
        'isVaccinated': true,
        'isNeutered': false,
      },
      {
        'catName': 'Nala',
        'breed': 'Ragdoll',
        'age': 4,
        'gender': 'Female',
        'color': 'Seal Bicolor',
        'description':
            'Gentle Ragdoll who goes limp when you hold her. Great with children.',
        'price': 12000.0,
        'isVaccinated': true,
        'isNeutered': true,
      },
    ];

    for (var i = 0; i < sampleListings.length && i < owners.length; i++) {
      final listing = sampleListings[i];
      final owner = owners[i];
      await _db.collection('cat_listings').add({
        'sellerId': owner['uid'],
        'sellerName': owner['name'],
        'catName': listing['catName'],
        'breed': listing['breed'],
        'age': listing['age'],
        'gender': listing['gender'],
        'color': listing['color'],
        'description': listing['description'],
        'price': listing['price'],
        'photoUrl': '', // empty in sample data
        'isVaccinated': listing['isVaccinated'],
        'isNeutered': listing['isNeutered'],
        'createdAt': Timestamp.fromDate(
            now.subtract(Duration(days: i * 2))),
        'isAvailable': true,
      });
      _log('✓ Added listing for ${listing['catName']} (${listing['breed']})');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paw Friend – Populate Sample Data'),
        backgroundColor: const Color(0xFF2D9E8A),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'This will add sample data to Firebase:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('• 5 Cat-specialist Vets'),
            const Text('• 5 Cat Owners (with login credentials)'),
            const Text('• 5 Cats (Persian, Siamese, Maine Coon, Bengal, Scottish Fold)'),
            const Text('• 8 Time Slots'),
            const Text('• 3 Vaccine Alerts (overdue, due soon, upcoming)'),
            const Text('• 3 Appointments'),
            const Text('• 3 Cat Marketplace Listings'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isPopulating ? null : _populateData,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D9E8A),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isPopulating
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('POPULATE DATA',
                      style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 24),
            const Text('Log Output:',
                style:
                    TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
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
                  itemBuilder: (context, index) => Text(
                    _logs[index],
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}