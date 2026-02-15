import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/vaccine_model.dart';

class VaccineAlertsScreen extends StatelessWidget {
  final String ownerId;
  const VaccineAlertsScreen({super.key, required this.ownerId});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: Column(
          children: [
            // Header without back button
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              decoration: const BoxDecoration(
                color: Color(0xFF2D9E8A),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Vaccine Alerts',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.vaccines,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 10),
            
            Expanded(
              child: StreamBuilder<List<VaccineModel>>(
                stream: fs.getVaccinesForOwner(ownerId),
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
                    return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline,
                                size: 64,
                                color: Colors.green.shade400),
                            const SizedBox(height: 16),
                            Text('No vaccine alerts 🎉',
                                style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey.shade600)),
                            const SizedBox(height: 8),
                            Text(
                                'All your pets are up to date!',
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 14)),
                          ],
                        ));
                  }
                  final vacs = snap.data!;
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: vacs.length,
                    itemBuilder: (_, i) {
                      final v = vacs[i];
                      Color bgColor;
                      Color dateColor;
                      if (v.isOverdue) {
                        bgColor = Colors.red.shade50;
                        dateColor = Colors.red;
                      } else if (v.isDueSoon) {
                        bgColor = Colors.orange.shade50;
                        dateColor = Colors.orange;
                      } else {
                        bgColor =
                            const Color(0xFFFFF3E0);
                        dateColor = Colors.orange;
                      }

                      return Container(
                        margin: const EdgeInsets.only(
                            bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius:
                              BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            // Left side
                            Row(children: [
                              const Text('🐕',
                                  style: TextStyle(
                                      fontSize: 24)),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(v.petName,
                                      style: const TextStyle(
                                          fontWeight:
                                              FontWeight.bold,
                                          fontSize: 15)),
                                  Row(children: [
                                    const Icon(
                                        Icons.vaccines,
                                        size: 12,
                                        color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(v.vaccineName,
                                        style: const TextStyle(
                                            color:
                                                Colors.grey,
                                            fontSize: 13)),
                                  ]),
                                ],
                              ),
                            ]),

                            // Right side
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.end,
                              children: [
                                Text(
                                  DateFormat('MMM d, y')
                                      .format(v.dueDate),
                                  style: TextStyle(
                                      color: dateColor,
                                      fontWeight:
                                          FontWeight.bold,
                                      fontSize: 13),
                                ),
                                if (v.isDueSoon && !v.isOverdue)
                                  const Row(children: [
                                    Icon(
                                        Icons.warning_amber,
                                        color: Colors.orange,
                                        size: 13),
                                    SizedBox(width: 3),
                                    Text('Due soon!',
                                        style: TextStyle(
                                            color:
                                                Colors.orange,
                                            fontSize: 12)),
                                  ]),
                                if (v.isOverdue)
                                  const Text('Overdue!',
                                      style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 12,
                                          fontWeight:
                                              FontWeight
                                                  .bold)),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}