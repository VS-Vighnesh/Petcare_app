import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/cat_listing_model.dart';

/// MyListingsScreen  — SELLER ONLY
/// ─────────────────────────────────
/// Tab 1 – My Listings : all cat_listings where sellerId == userId
/// Tab 2 – Requests    : purchase requests where sellerId == userId
///
/// Seller can:  ✅ Accept  ❌ Reject
///
/// After accepting the seller sees an info banner:
///   "Waiting for [buyer] to complete payment."
///
/// The BUYER is the one who pays — via MyRequestsScreen.
/// No payment is ever triggered from this screen.

class MyListingsScreen extends StatefulWidget {
  final String userId;
  final String userName;
  const MyListingsScreen(
      {super.key, required this.userId, required this.userName});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ───────────────────────────────────────────────
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF2D9E8A),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Title
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 16, 0),
                    child: Row(children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back,
                            color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Text(
                        'My Listings & Requests',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                    ]),
                  ),

                  // Tab bar
                  TabBar(
                    controller: _tabs,
                    indicatorColor: Colors.white,
                    indicatorWeight: 3,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white60,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                    tabs: [
                      const Tab(text: 'My Listings'),
                      // Requests tab shows live pending count badge
                      Tab(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('cat_purchase_requests')
                              .where('sellerId',
                                  isEqualTo: widget.userId)
                              .where('status', isEqualTo: 'pending')
                              .snapshots(),
                          builder: (_, snap) {
                            final count = snap.hasData
                                ? snap.data!.docs.length
                                : 0;
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('Requests'),
                                if (count > 0) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius:
                                          BorderRadius.circular(10),
                                    ),
                                    child: Text('$count',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.white,
                                            fontWeight:
                                                FontWeight.bold)),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Tabs ─────────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _MyListingsTab(userId: widget.userId),
                  _RequestsTab(userId: widget.userId),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// TAB 1 — My Listings
// ══════════════════════════════════════════════════════════════════
class _MyListingsTab extends StatelessWidget {
  final String userId;
  const _MyListingsTab({required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('cat_listings')
          .where('sellerId', isEqualTo: userId)
          .snapshots(),
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return _empty(
              "You haven't listed any cats yet",
              'Go to the marketplace and tap "Sell" to list one.');
        }
        final listings =
            docs.map((d) => CatListingModel.fromFirestore(d)).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: listings.length,
          itemBuilder: (_, i) =>
              _listingCard(context, listings[i]),
        );
      },
    );
  }

  Widget _listingCard(BuildContext context, CatListingModel l) {
    final available = l.isAvailable;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFF2D9E8A).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: l.photoUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(l.photoUrl,
                          fit: BoxFit.cover))
                  : const Center(
                      child: Text('🐈',
                          style: TextStyle(fontSize: 32))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(l.catName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15)),
                      ),
                      // Status pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: available
                              ? Colors.green.shade50
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: available
                                  ? Colors.green.shade300
                                  : Colors.red.shade300),
                        ),
                        child: Text(
                          available ? 'Active' : 'Sold',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: available
                                  ? Colors.green.shade700
                                  : Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text('${l.breed} • ${l.gender} • ${l.age} months',
                      style: const TextStyle(
                          color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text('₹${_fmtPrice(l.price)}',
                      style: const TextStyle(
                          color: Color(0xFF2D9E8A),
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(
                    'Listed ${DateFormat('MMM d, y').format(l.createdAt)}',
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 11),
                  ),
                  // Remove button only for active listings
                  if (available) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: Colors.red.shade300),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(
                              vertical: 6),
                        ),
                        icon: Icon(Icons.delete_outline,
                            size: 16, color: Colors.red.shade400),
                        label: Text('Remove Listing',
                            style: TextStyle(
                                color: Colors.red.shade400,
                                fontSize: 13)),
                        onPressed: () =>
                            _confirmDelete(context, l.id, l.catName),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, String id, String name) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove Listing?'),
        content: Text('Remove $name from the marketplace?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await FirebaseFirestore.instance
                  .collection('cat_listings')
                  .doc(id)
                  .delete();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Listing removed')));
              }
            },
            child: const Text('Remove',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  static String _fmtPrice(double p) {
    final s = p.toStringAsFixed(0);
    if (s.length <= 3) return s;
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final buf = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) buf.write(',');
      buf.write(rest[i]);
    }
    return '${buf.toString()},$last3';
  }

  Widget _empty(String title, String sub) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🐈', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 17,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(sub,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.grey.shade500, fontSize: 13)),
            ],
          ),
        ),
      );
}

// ══════════════════════════════════════════════════════════════════
// TAB 2 — Purchase Requests (Seller view)
// ══════════════════════════════════════════════════════════════════
class _RequestsTab extends StatelessWidget {
  final String userId;
  const _RequestsTab({required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('cat_purchase_requests')
          .where('sellerId', isEqualTo: userId)
          .snapshots(),
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) return _empty();

        final requests = docs
            .map((d) => {'id': d.id, ...d.data() as Map<String, dynamic>})
            .toList()
          ..sort((a, b) {
            if (a['status'] == 'pending' && b['status'] != 'pending') {
              return -1;
            }
            if (b['status'] == 'pending' && a['status'] != 'pending') {
              return 1;
            }
            final aTs = a['submittedAt'] as Timestamp?;
            final bTs = b['submittedAt'] as Timestamp?;
            if (aTs == null || bTs == null) return 0;
            return bTs.compareTo(aTs);
          });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          itemBuilder: (_, i) =>
              _requestCard(context, requests[i]),
        );
      },
    );
  }

  Widget _requestCard(
      BuildContext context, Map<String, dynamic> req) {
    final status = req['status'] as String? ?? 'pending';
    final submittedAt = req['submittedAt'] as Timestamp?;
    final dateStr = submittedAt != null
        ? DateFormat('MMM d, y • h:mm a')
            .format(submittedAt.toDate())
        : 'Just now';

    // Status appearance
    Color statusColor;
    IconData statusIcon;
    String statusLabel;
    switch (status) {
      case 'accepted':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusLabel = 'Accepted';
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        statusLabel = 'Rejected';
        break;
      case 'paid':
        statusColor = Colors.blue;
        statusIcon = Icons.payments;
        statusLabel = 'Payment Done';
        break;
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.pending_actions;
        statusLabel = 'Pending';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      elevation: status == 'pending' ? 3 : 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Cat + status ───────────────────────────────────────
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D9E8A).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('🐈',
                    style: TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(req['catName'] ?? 'Cat',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                    Text(req['catBreed'] ?? '',
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
              // Status chip
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: statusColor.withOpacity(0.4)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(statusIcon, size: 13, color: statusColor),
                  const SizedBox(width: 4),
                  Text(statusLabel,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor)),
                ]),
              ),
            ]),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // ── Buyer details ──────────────────────────────────────
            _row(Icons.person, 'Buyer', req['buyerName'] ?? '—'),
            const SizedBox(height: 6),
            _row(Icons.phone, 'Phone', req['phone'] ?? '—'),
            const SizedBox(height: 6),
            _row(Icons.home, 'Address', req['address'] ?? '—'),
            const SizedBox(height: 6),
            _row(Icons.work, 'Occupation',
                req['occupation'] ?? '—'),
            const SizedBox(height: 6),
            _row(Icons.house, 'Home Type',
                req['homeType'] ?? '—'),
            const SizedBox(height: 6),
            _row(Icons.star, 'Experience',
                req['catExperience'] ?? '—'),
            if ((req['reasonForAdoption'] ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              _row(Icons.favorite, 'Reason',
                  req['reasonForAdoption']),
            ],
            const SizedBox(height: 6),
            _row(Icons.access_time, 'Submitted', dateStr),

            // Welfare agreement
            if (req['agreedToWelfare'] == true) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(children: [
                  Icon(Icons.verified_user,
                      size: 16, color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        'Agreed to all animal welfare conditions',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.green.shade800,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
            ],

            const SizedBox(height: 14),

            // ── PENDING: Accept / Reject buttons ──────────────────
            if (status == 'pending')
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.red.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(
                          vertical: 10),
                    ),
                    icon: Icon(Icons.close,
                        size: 16, color: Colors.red.shade400),
                    label: Text('Reject',
                        style: TextStyle(
                            color: Colors.red.shade400,
                            fontWeight: FontWeight.bold)),
                    onPressed: () => _action(context, req['id'],
                        'rejected', req['buyerName'] ?? 'buyer'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D9E8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(
                          vertical: 10),
                    ),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Accept',
                        style:
                            TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () => _action(context, req['id'],
                        'accepted', req['buyerName'] ?? 'buyer'),
                  ),
                ),
              ]),

            // ── ACCEPTED: info banner — buyer will pay ─────────────
            // Seller does NOT see a payment button — the buyer pays.
            if (status == 'accepted') ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle,
                        color: Colors.green.shade600, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Request Accepted!',
                            style: TextStyle(
                                color: Colors.green.shade800,
                                fontWeight: FontWeight.bold,
                                fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${req['buyerName']} has been notified and will complete the payment from their end.',
                            style: TextStyle(
                                color: Colors.green.shade700,
                                fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Waiting indicator
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.orange.shade200),
                ),
                child: Row(children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.orange.shade600),
                  ),
                  const SizedBox(width: 10),
                  Text('Waiting for buyer to complete payment…',
                      style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ]),
              ),
            ],

            // ── PAID: success banner ───────────────────────────────
            if (status == 'paid')
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(children: [
                  Icon(Icons.payments,
                      color: Colors.blue.shade700, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Payment Received! 🎉',
                            style: TextStyle(
                                color: Colors.blue.shade800,
                                fontWeight: FontWeight.bold,
                                fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          '${req['buyerName']} has completed the payment. Your cat is sold!',
                          style: TextStyle(
                              color: Colors.blue.shade700,
                              fontSize: 12),
                        ),
                        if (req['transactionId'] != null) ...[
                          const SizedBox(height: 4),
                          Text('Txn: ${req['transactionId']}',
                              style: TextStyle(
                                  color: Colors.blue.shade500,
                                  fontSize: 11)),
                        ],
                      ],
                    ),
                  ),
                ]),
              ),

            // ── REJECTED ──────────────────────────────────────────
            if (status == 'rejected')
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  Icon(Icons.info_outline,
                      color: Colors.red.shade400, size: 16),
                  const SizedBox(width: 8),
                  Text('Request rejected.',
                      style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12)),
                ]),
              ),
          ],
        ),
      ),
    );
  }

  // ── Action: accept or reject ────────────────────────────────────
  void _action(BuildContext context, String requestId,
      String action, String buyerName) {
    final isAccept = action == 'accepted';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: Text(isAccept ? 'Accept Request?' : 'Reject Request?'),
        content: Text(isAccept
            ? 'Accept $buyerName\'s request? They will be notified to complete the payment.'
            : 'Reject $buyerName\'s request? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor:
                    isAccept ? const Color(0xFF2D9E8A) : Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await FirebaseFirestore.instance
                  .collection('cat_purchase_requests')
                  .doc(requestId)
                  .update({'status': action});
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(isAccept
                      ? '✅ Request accepted! Buyer will now complete payment.'
                      : 'Request rejected.'),
                  backgroundColor: isAccept
                      ? const Color(0xFF2D9E8A)
                      : Colors.red,
                ));
              }
            },
            child: Text(isAccept ? 'Accept' : 'Reject',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text('$label:',
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      );

  Widget _empty() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined,
                size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('No purchase requests yet',
                style: TextStyle(
                    fontSize: 17,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(
                'When buyers express interest\nin your cats, it\'ll show here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.grey.shade500, fontSize: 13)),
          ],
        ),
      );
}