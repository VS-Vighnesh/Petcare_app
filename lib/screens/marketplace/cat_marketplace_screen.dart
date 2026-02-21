import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/cat_listing_model.dart';
import 'sell_cat_screen.dart';
import 'buy_cat_form_screen.dart';
import 'my_listings_screen.dart';
import 'my_requests_screen.dart';

class CatMarketplaceScreen extends StatefulWidget {
  final String userId;
  final String userName;
  const CatMarketplaceScreen(
      {super.key, required this.userId, required this.userName});

  @override
  State<CatMarketplaceScreen> createState() =>
      _CatMarketplaceScreenState();
}

class _CatMarketplaceScreenState extends State<CatMarketplaceScreen> {
  String _filterBreed = 'All';
  String _filterGender = 'All';

  final List<String> _breeds = [
    'All', 'Persian', 'Siamese', 'Maine Coon', 'Bengal', 'Ragdoll',
    'British Shorthair', 'Sphynx', 'Scottish Fold', 'Abyssinian',
    'Russian Blue', 'Mixed / Other',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF2D9E8A),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title row — uses icon buttons to avoid overflow
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 8, 8, 0),
                    child: Row(
                      children: [
                        // Back
                        IconButton(
                          icon: const Icon(Icons.arrow_back,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        // Title
                        const Expanded(
                          child: Text(
                            'Cat Marketplace 🐈',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // ── My Requests (buyer inbox) ──────────────
                        // Shows orange dot when a request is accepted
                        _HeaderIconBtn(
                          icon: Icons.inbox_outlined,
                          tooltip: 'My Requests',
                          badgeStream: FirebaseFirestore.instance
                              .collection('cat_purchase_requests')
                              .where('buyerId',
                                  isEqualTo: widget.userId)
                              .where('status', isEqualTo: 'accepted')
                              .snapshots(),
                          badgeColor: Colors.orange,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MyRequestsScreen(
                                userId: widget.userId,
                                userName: widget.userName,
                              ),
                            ),
                          ),
                        ),

                        // ── My Listings (seller view) ──────────────
                        // Shows red dot when a new purchase request arrives
                        _HeaderIconBtn(
                          icon: Icons.store_outlined,
                          tooltip: 'My Listings',
                          badgeStream: FirebaseFirestore.instance
                              .collection('cat_purchase_requests')
                              .where('sellerId',
                                  isEqualTo: widget.userId)
                              .where('status', isEqualTo: 'pending')
                              .snapshots(),
                          badgeColor: Colors.red,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MyListingsScreen(
                                userId: widget.userId,
                                userName: widget.userName,
                              ),
                            ),
                          ),
                        ),

                        // ── Sell button ────────────────────────────
                        GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SellCatScreen(
                                userId: widget.userId,
                                userName: widget.userName,
                              ),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add,
                                    size: 15,
                                    color: Color(0xFF2D9E8A)),
                                SizedBox(width: 4),
                                Text('Sell',
                                    style: TextStyle(
                                        color: Color(0xFF2D9E8A),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Breed filter
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: [
                        _filterChip('All Breeds', _filterBreed == 'All',
                            () => setState(() => _filterBreed = 'All')),
                        ..._breeds.skip(1).map((b) => Padding(
                              padding:
                                  const EdgeInsets.only(left: 6),
                              child: _filterChip(
                                  b,
                                  _filterBreed == b,
                                  () => setState(
                                      () => _filterBreed = b)),
                            )),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Gender filter
                  Padding(
                    padding: const EdgeInsets.only(left: 16, bottom: 16),
                    child: Row(children: [
                      _filterChip('All', _filterGender == 'All',
                          () => setState(() => _filterGender = 'All')),
                      const SizedBox(width: 6),
                      _filterChip('Male', _filterGender == 'Male',
                          () => setState(
                              () => _filterGender = 'Male')),
                      const SizedBox(width: 6),
                      _filterChip('Female', _filterGender == 'Female',
                          () => setState(
                              () => _filterGender = 'Female')),
                    ]),
                  ),
                ],
              ),
            ),

            // ── Listings ─────────────────────────────────────────────
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('cat_listings')
                    .snapshots(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(
                        child: Text('Error: ${snap.error}'));
                  }
                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return _emptyState('No cats listed yet',
                        'Be the first to list a cat!');
                  }

                  var listings = snap.data!.docs
                      .map((d) => CatListingModel.fromFirestore(d))
                      .toList();
                  listings =
                      listings.where((l) => l.isAvailable).toList();
                  listings.sort(
                      (a, b) => b.createdAt.compareTo(a.createdAt));

                  if (listings.isEmpty) {
                    return _emptyState(
                        'No cats available', 'Check back soon!');
                  }

                  var filtered = listings;
                  if (_filterBreed != 'All') {
                    filtered = filtered
                        .where((l) => l.breed == _filterBreed)
                        .toList();
                  }
                  if (_filterGender != 'All') {
                    filtered = filtered
                        .where((l) => l.gender == _filterGender)
                        .toList();
                  }

                  if (filtered.isEmpty) {
                    return _emptyState('No cats match your filters',
                        'Try "All Breeds" or "All" gender');
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) =>
                        _listingCard(context, filtered[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Listing card ─────────────────────────────────────────────────
  Widget _listingCard(BuildContext context, CatListingModel listing) {
    final isMyListing = listing.sellerId == widget.userId;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo
          Stack(children: [
            listing.photoUrl.isNotEmpty
                ? Image.network(listing.photoUrl,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _photoPlaceholder())
                : _photoPlaceholder(),
            if (isMyListing)
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(20)),
                  child: const Text('Your Listing',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ),
          ]),

          // Details
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Text(listing.catName,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    Text(
                      listing.gender == 'Male'
                          ? '♂ Male'
                          : '♀ Female',
                      style: TextStyle(
                        color: listing.gender == 'Male'
                            ? Colors.blue
                            : Colors.pink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${listing.breed} • ${listing.age} month${listing.age == 1 ? '' : 's'} old',
                  style: const TextStyle(
                      color: Colors.grey, fontSize: 13),
                ),
                if (listing.color.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(listing.color,
                      style: const TextStyle(
                          color: Colors.grey, fontSize: 13)),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (listing.isVaccinated)
                      _badge('Vaccinated', Colors.green),
                    if (listing.isNeutered)
                      _badge('Neutered', Colors.blue),
                  ],
                ),
                if (listing.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(listing.description,
                      style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('₹${_fmtPrice(listing.price)}',
                            style: const TextStyle(
                                color: Color(0xFF2D9E8A),
                                fontWeight: FontWeight.bold,
                                fontSize: 18)),
                        Text('By ${listing.sellerName}',
                            style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 12)),
                      ],
                    ),
                    if (isMyListing)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFF2D9E8A)),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10)),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MyListingsScreen(
                              userId: widget.userId,
                              userName: widget.userName,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.manage_accounts,
                            size: 16,
                            color: Color(0xFF2D9E8A)),
                        label: const Text('Manage',
                            style: TextStyle(
                                color: Color(0xFF2D9E8A),
                                fontWeight: FontWeight.bold)),
                      )
                    else
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF2D9E8A),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 8),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BuyCatFormScreen(
                              listing: listing,
                              buyerId: widget.userId,
                              buyerName: widget.userName,
                            ),
                          ),
                        ),
                        child: const Text("I'm Interested",
                            style: TextStyle(
                                fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ],
            ),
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

  Widget _photoPlaceholder() => Container(
        width: double.infinity,
        height: 200,
        color: const Color(0xFF2D9E8A).withOpacity(0.1),
        child: const Center(
            child: Text('🐈', style: TextStyle(fontSize: 64))),
      );

  Widget _badge(String text, Color color) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Text(text,
            style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      );

  Widget _filterChip(
          String label, bool selected, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white
                : Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected
                    ? Colors.white
                    : Colors.white.withOpacity(0.4)),
          ),
          child: Text(label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFF2D9E8A)
                    : Colors.white,
                fontSize: 12,
                fontWeight: selected
                    ? FontWeight.bold
                    : FontWeight.normal,
              )),
        ),
      );

  Widget _emptyState(String title, String subtitle) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🐈', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(title,
                style: TextStyle(
                    fontSize: 18, color: Colors.grey.shade600)),
            const SizedBox(height: 8),
            Text(subtitle,
                style: TextStyle(
                    color: Colors.grey.shade500, fontSize: 14),
                textAlign: TextAlign.center),
          ],
        ),
      );
}

// ── Small reusable icon button with live badge ─────────────────────
class _HeaderIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Stream<QuerySnapshot> badgeStream;
  final Color badgeColor;
  final VoidCallback onTap;

  const _HeaderIconBtn({
    required this.icon,
    required this.tooltip,
    required this.badgeStream,
    required this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: badgeStream,
      builder: (_, snap) {
        final count =
            snap.hasData ? snap.data!.docs.length : 0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: tooltip,
              icon: Icon(icon, color: Colors.white, size: 22),
              onPressed: onTap,
            ),
            if (count > 0)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}