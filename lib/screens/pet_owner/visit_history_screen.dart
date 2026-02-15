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
                const Text('Visit History',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
              ]),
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
                      return const Center(
                          child: Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(Icons.history,
                                  size: 64,
                                  color: Colors.grey),
                              SizedBox(height: 16),
                              Text('No visit history yet',
                                  style:
                                      TextStyle(fontSize: 18)),
                              SizedBox(height: 8),
                              Text(
                                  'Completed appointments will appear here',
                                  style: TextStyle(
                                      color: Colors.grey)),
                            ],
                          ));
                    }
                    final hist = snap.data!;
                    return ListView.builder(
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
      ),
    );
  }
}