import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/cat_listing_model.dart';
import 'mock_payment_screen.dart';

/// MyRequestsScreen — BUYER ONLY
/// ──────────────────────────────
/// Shows all cat_purchase_requests where buyerId == userId.
///
/// Status flow the buyer sees:
///   🟡 Pending  → "Waiting for seller to review your request."
///   🟠 Rejected → "Unfortunately the seller rejected your request."
///   🟢 Accepted → "Great news! Tap Pay Now to complete purchase." [PAY NOW btn]
///   🔵 Paid     → "Payment complete! 🎉"

class MyRequestsScreen extends StatelessWidget {
  final String userId;
  final String userName;

  const MyRequestsScreen(
      {super.key, required this.userId, required this.userName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(4, 12, 16, 20),
              decoration: const BoxDecoration(
                color: Color(0xFF2D9E8A),
                borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(24)),
              ),
              child: Row(children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('My Requests',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 2),
                      Text('Track your cat adoption requests',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12)),
                    ],
                  ),
                ),
              ]),
            ),

            // ── Request list ────────────────────────────────────────
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('cat_purchase_requests')
                    .where('buyerId', isEqualTo: userId)
                    .snapshots(),
                builder: (ctx, snap) {
                  if (!snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator());
                  }
                  final docs = snap.data!.docs;
                  if (docs.isEmpty) return _empty();

                  final requests = docs
                      .map((d) => {
                            'id': d.id,
                            ...d.data() as Map<String, dynamic>
                          })
                      .toList()
                    ..sort((a, b) {
                      // accepted first (pay now), then paid, then by date
                      final order = {'accepted': 0, 'paid': 1, 'pending': 2, 'rejected': 3};
                      final aO = order[a['status']] ?? 2;
                      final bO = order[b['status']] ?? 2;
                      if (aO != bO) return aO.compareTo(bO);
                      final aTs = a['submittedAt'] as Timestamp?;
                      final bTs = b['submittedAt'] as Timestamp?;
                      if (aTs == null || bTs == null) return 0;
                      return bTs.compareTo(aTs);
                    });

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: requests.length,
                    itemBuilder: (_, i) =>
                        _RequestCard(
                          req: requests[i],
                          userId: userId,
                          userName: userName,
                        ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined,
                size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text("No requests yet",
                style: TextStyle(
                    fontSize: 17,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(
                'Tap "I\'m Interested" on a listing\nto send an adoption request.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.grey.shade500, fontSize: 13)),
          ],
        ),
      );
}

// ── Stateful card so it can fetch live price & handle loading ─────────
class _RequestCard extends StatefulWidget {
  final Map<String, dynamic> req;
  final String userId;
  final String userName;

  const _RequestCard({
    required this.req,
    required this.userId,
    required this.userName,
  });

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  double? _livePrice;
  bool _payLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchPriceIfNeeded();
  }

  /// If the request doc has a price field use it directly.
  /// Otherwise fetch it from the cat_listings doc.
  Future<void> _fetchPriceIfNeeded() async {
    final priceInReq = (widget.req['price'] as num?)?.toDouble();
    if (priceInReq != null && priceInReq > 0) {
      if (mounted) setState(() => _livePrice = priceInReq);
      return;
    }
    // Fall back: fetch from the listing
    final listingId = widget.req['listingId'] as String?;
    if (listingId == null || listingId.isEmpty) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('cat_listings')
          .doc(listingId)
          .get();
      if (!snap.exists || !mounted) return;
      final data = snap.data() as Map<String, dynamic>;
      final price = (data['price'] as num?)?.toDouble();
      if (price != null && mounted) setState(() => _livePrice = price);
    } catch (_) {}
  }

  Future<void> _goToPayment() async {
    if (_payLoading) return;
    setState(() => _payLoading = true);

    final listingId = widget.req['listingId'] as String? ?? '';

    try {
      final snap = await FirebaseFirestore.instance
          .collection('cat_listings')
          .doc(listingId)
          .get();

      if (!mounted) return;

      if (!snap.exists) {
        // Listing was deleted — show error, can't proceed without listing model
        setState(() => _payLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Listing no longer found. Please contact the seller.'),
          ),
        );
        return;
      }

      final listing = CatListingModel.fromFirestore(snap);
      // Cache the live price
      if (mounted) setState(() => _livePrice = listing.price);

      setState(() => _payLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MockPaymentScreen(
            listing: listing,
            buyerId: widget.userId,
            buyerName: widget.userName,
            buyerPhone: widget.req['phone'] as String? ?? '',
            purchaseRequestId: widget.req['id'] as String,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _payLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.req;
    final status = req['status'] as String? ?? 'pending';
    final submittedAt = req['submittedAt'] as Timestamp?;
    final dateStr = submittedAt != null
        ? DateFormat('MMM d, y').format(submittedAt.toDate())
        : 'Just now';

    // Determine price to display — use live fetched price or req price
    final displayPrice = _livePrice ??
        (req['price'] as num?)?.toDouble() ??
        (req['amountRupees'] as num?)?.toDouble();

    final priceText = displayPrice != null && displayPrice > 0
        ? '₹${_fmtPrice(displayPrice)}'
        : displayPrice == 0 ? 'Free' : 'Fetching…';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      elevation: status == 'accepted' ? 4 : 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Cat summary ────────────────────────────────────────
            Row(children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D9E8A).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('🐈',
                    style: TextStyle(fontSize: 28)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(req['catName'] ?? 'Cat',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    Text(req['catBreed'] ?? '',
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text('Seller: ${req['sellerName'] ?? ''}',
                        style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12)),
                    // ── Price: fetched live, never shows ₹0 unless truly free
                    Row(children: [
                      Text(
                        'Price: $priceText',
                        style: const TextStyle(
                            color: Color(0xFF2D9E8A),
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                      ),
                      if (_livePrice == null) ...[
                        const SizedBox(width: 6),
                        const SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: Color(0xFF2D9E8A),
                          ),
                        ),
                      ],
                    ]),
                  ],
                ),
              ),
              // Status badge
              _statusBadge(status),
            ]),

            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // ── Request meta ───────────────────────────────────────
            Row(children: [
              Icon(Icons.calendar_today,
                  size: 13, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Text('Submitted: $dateStr',
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey.shade600)),
            ]),

            const SizedBox(height: 14),

            // ── Status-specific content ────────────────────────────

            // PENDING
            if (status == 'pending')
              _infoBanner(
                icon: Icons.hourglass_top_rounded,
                color: Colors.orange,
                title: 'Request Submitted',
                message:
                    'Your request is under review by the seller. Please wait for their decision.',
              ),

            // REJECTED
            if (status == 'rejected')
              _infoBanner(
                icon: Icons.cancel_outlined,
                color: Colors.red,
                title: 'Request Rejected',
                message:
                    'Unfortunately the seller has rejected your request for this cat.',
              ),

            // PAID — show success, NO Pay Now button
            if (status == 'paid') ...[
              _infoBanner(
                icon: Icons.check_circle,
                color: Colors.green,
                title: 'Payment Complete! 🎉',
                message: req['transactionId'] != null
                    ? 'Your payment was successful. Txn ID: ${req['transactionId']}'
                    : 'Your payment was successful. Enjoy your new cat!',
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.pets, color: Colors.green.shade700, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Adoption confirmed! 🐈',
                      style: TextStyle(
                          color: Colors.green.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],

            // ACCEPTED → show "Pay Now" button (disappears once status=paid)
            if (status == 'accepted') ...[
              _infoBanner(
                icon: Icons.celebration,
                color: Colors.green,
                title: 'Request Accepted! 🎉',
                message:
                    'Great news! The seller has accepted your request. Complete the payment below to confirm your adoption.',
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B48FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 4,
                  ),
                  icon: _payLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.payment, size: 20),
                  label: Text(
                    _payLoading ? 'Loading…' : 'Pay Now',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  onPressed: _payLoading ? null : _goToPayment,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color color;
    String label;
    IconData icon;
    switch (status) {
      case 'accepted':
        color = Colors.green;
        label = 'Accepted';
        icon = Icons.check_circle;
        break;
      case 'rejected':
        color = Colors.red;
        label = 'Rejected';
        icon = Icons.cancel;
        break;
      case 'paid':
        color = Colors.green;
        label = 'Paid ✓';
        icon = Icons.payments;
        break;
      default:
        color = Colors.orange;
        label = 'Pending';
        icon = Icons.hourglass_top;
    }
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: color)),
      ]),
    );
  }

  Widget _infoBanner({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(message,
                      style: TextStyle(
                          color: color.withOpacity(0.85),
                          fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      );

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
}