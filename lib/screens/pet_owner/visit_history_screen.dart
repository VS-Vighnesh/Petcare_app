import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/appointment_model.dart';

class VisitHistoryScreen extends StatelessWidget {
  final String ownerId;
  const VisitHistoryScreen({super.key, required this.ownerId});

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
                    'Visit History',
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
                      Icons.history,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 10),
            
            Expanded(
              child: FutureBuilder<List<AppointmentModel>>(
                future: fs.getHistoryForOwner(ownerId),
                builder: (ctx, snap) {
                  if (snap.connectionState ==
                      ConnectionState.waiting) {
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
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history,
                                size: 64,
                                color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            Text('No visit history yet',
                                style:
                                    TextStyle(
                                        fontSize: 18,
                                        color: Colors.grey.shade600)),
                            const SizedBox(height: 8),
                            Text(
                                'Completed appointments will appear here',
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 14)),
                          ],
                        ));
                  }
                  final hist = snap.data!;
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: hist.length,
                    itemBuilder: (_, i) {
                      final a = hist[i];
                      return Card(
                        margin: const EdgeInsets.only(
                            bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment
                                        .spaceBetween,
                                children: [
                                  Row(children: [
                                    const Text('🐕',
                                        style: TextStyle(
                                            fontSize: 26)),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment
                                              .start,
                                      children: [
                                        Text(a.petName,
                                            style: const TextStyle(
                                                fontWeight:
                                                    FontWeight
                                                        .bold,
                                                fontSize: 15)),
                                        Text(
                                          '${a.visitType} • ${a.vetName}',
                                          style: const TextStyle(
                                              color:
                                                  Colors.grey,
                                              fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ]),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment
                                            .end,
                                    children: [
                                      Text(
                                        DateFormat('MMM d, y')
                                            .format(a.date),
                                        style: const TextStyle(
                                            color:
                                                Colors.grey,
                                            fontSize: 12,
                                            fontWeight:
                                                FontWeight
                                                    .w600),
                                      ),
                                      Text(
                                        a.timeSlot,
                                        style: const TextStyle(
                                            color:
                                                Colors.grey,
                                            fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius:
                                      BorderRadius.circular(8),
                                ),
                                child: Row(
                                    mainAxisSize:
                                        MainAxisSize.min,
                                    children: [
                                      Icon(
                                          Icons
                                              .check_circle_outline,
                                          size: 13,
                                          color: Colors
                                              .green.shade700),
                                      const SizedBox(width: 6),
                                      Text(
                                        'COMPLETED',
                                        style: TextStyle(
                                            color: Colors.green
                                                .shade700,
                                            fontSize: 12,
                                            fontWeight:
                                                FontWeight
                                                    .w600),
                                      ),
                                    ]),
                              ),
                            ],
                          ),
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