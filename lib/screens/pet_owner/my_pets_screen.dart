import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/pet_model.dart';
import 'add_pet_screen.dart';

class MyPetsScreen extends StatelessWidget {
  final String userId;
  const MyPetsScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const Text('My Cats 🐈',
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 10),
              Expanded(
                child: StreamBuilder<List<PetModel>>(
                  stream: fs.getPetsForOwner(userId),
                  builder: (ctx, snap) {
                    if (!snap.hasData) {
                      return const Center(
                          child: CircularProgressIndicator());
                    }
                    final pets = snap.data!;
                    return Column(children: [
                      Expanded(
                        child: pets.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    const Text('🐈',
                                        style: TextStyle(fontSize: 64)),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No cats yet. Add one!',
                                      style: TextStyle(
                                          fontSize: 18,
                                          color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                itemCount: pets.length,
                                itemBuilder: (_, i) {
                                  final p = pets[i];
                                  return Card(
                                    margin: const EdgeInsets.only(
                                        bottom: 10),
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(14),
                                    ),
                                    child: ListTile(
                                      contentPadding:
                                          const EdgeInsets.all(14),
                                      leading: p.photoUrl != null
                                          ? CircleAvatar(
                                              radius: 28,
                                              backgroundImage:
                                                  NetworkImage(
                                                      p.photoUrl!),
                                              backgroundColor:
                                                  Colors.grey.shade200,
                                            )
                                          : CircleAvatar(
                                              radius: 28,
                                              backgroundColor: const Color(
                                                      0xFF2D9E8A)
                                                  .withOpacity(0.1),
                                              child: const Text('🐈',
                                                  style: TextStyle(
                                                      fontSize: 28)),
                                            ),
                                      title: Text(p.name,
                                          style: const TextStyle(
                                              fontWeight:
                                                  FontWeight.bold)),
                                      subtitle: Text(
                                          '${p.species} • ${p.breed}'),
                                      trailing: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text('Age: ${p.age} yrs',
                                              style: const TextStyle(
                                                  fontSize: 12)),
                                          Text(
                                              'Weight: ${p.weight} kg',
                                              style: const TextStyle(
                                                  fontSize: 12)),
                                          if (p.lastVisit != null)
                                            Text(
                                              'Last: ${DateFormat('MMM d, y').format(p.lastVisit!)}',
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2D9E8A),
                          foregroundColor: Colors.white,
                          minimumSize:
                              const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(14)),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  AddPetScreen(userId: userId)),
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('Add New Cat',
                            style: TextStyle(fontSize: 16)),
                      ),
                    ]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}