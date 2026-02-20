import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/cat_listing_model.dart';
import 'sell_cat_screen.dart';
import 'buy_cat_form_screen.dart';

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
    'All',
    'Persian',
    'Siamese',
    'Maine Coon',
    'Bengal',
    'Ragdoll',
    'British Shorthair',
    'Sphynx',
    'Scottish Fold',
    'Abyssinian',
    'Russian Blue',
    'Mixed / Other',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              decoration: const BoxDecoration(
                color: Color(0xFF2D9E8A),
                borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Text(
                          'Cat Marketplace 🐈',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ]),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF2D9E8A),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SellCatScreen(
                              userId: widget.userId,
                              userName: widget.userName,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Sell',
                            style: TextStyle(
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Breed filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _filterChip(
                          'All Breeds',
                          _filterBreed == 'All',
                          () => setState(() => _filterBreed = 'All')),
                      ..._breeds.skip(1).map((b) => Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: _filterChip(
                                b,
                                _filterBreed == b,
                                () => setState(
                                    () => _filterBreed = b)),
                          )),
                    ]),
                  ),
                  const SizedBox(height: 8),

                  // Gender filter chips
                  Row(children: [
                    _filterChip(
                        'All',
                        _filterGender == 'All',
                        () => setState(() => _filterGender = 'All')),
                    const SizedBox(width: 6),
                    _filterChip(
                        'Male',
                        _filterGender == 'Male',
                        () => setState(() => _filterGender = 'Male')),
                    const SizedBox(width: 6),
                    _filterChip(
                        'Female',
                        _filterGender == 'Female',
                        () => setState(
                            () => _filterGender = 'Female')),
                  ]),
                ],
              ),
            ),

            // Listings
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                // FIX: No where/orderBy clauses at all — fetch the
                // entire collection and do ALL filtering in memory.
                // This avoids ALL Firestore index requirements.
                stream: FirebaseFirestore.instance
                    .collection('cat_listings')
                    .snapshots(),
                builder: (ctx, snap) {
                  // Show loader only on very first load
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator());
                  }

                  if (snap.hasError) {
                    return Center(
                      child: Text('Error: ${snap.error}'),
                    );
                  }

                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return _emptyState('No cats listed yet',
                        'Be the first to list a cat!');
                  }

                  // Parse ALL listings from Firestore
                  var listings = snap.data!.docs
                      .map((d) => CatListingModel.fromFirestore(d))
                      .toList();

                  // Filter only available listings in memory
                  listings = listings
                      .where((l) => l.isAvailable)
                      .toList();

                  // Sort newest first in memory
                  listings.sort(
                      (a, b) => b.createdAt.compareTo(a.createdAt));

                  // No listings available at all
                  if (listings.isEmpty) {
                    return _emptyState('No cats listed yet',
                        'Be the first to list a cat!');
                  }

                  // Apply breed filter
                  var filtered = listings;
                  if (_filterBreed != 'All') {
                    filtered = filtered
                        .where((l) => l.breed == _filterBreed)
                        .toList();
                  }

                  // Apply gender filter
                  if (_filterGender != 'All') {
                    filtered = filtered
                        .where((l) => l.gender == _filterGender)
                        .toList();
                  }

                  // Filters returned nothing — show all available instead
                  if (filtered.isEmpty) {
                    return _emptyState(
                      'No cats match your filters',
                      'Try "All Breeds" or "All" gender to see listings',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) =>
                        _buildListingCard(filtered[i], context),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListingCard(
      CatListingModel listing, BuildContext context) {
    final isMyListing = listing.sellerId == widget.userId;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo area
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16)),
                child: listing.photoUrl.isNotEmpty
                    ? Image.network(
                        listing.photoUrl,
                        width: double.infinity,
                        height: 200,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _photoPlaceholder(),
                      )
                    : _photoPlaceholder(),
              ),
              // Price badge
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2D9E8A),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '₹${NumberFormat('#,##,###').format(listing.price)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14),
                  ),
                ),
              ),
              if (isMyListing)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Your Listing',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),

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
                    Text(
                      listing.catName,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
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
                  Text(
                    listing.color,
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 8),

                // Health badges
                Wrap(
                  spacing: 8,
                  children: [
                    if (listing.isVaccinated)
                      _badge('Vaccinated', Colors.green),
                    if (listing.isNeutered)
                      _badge('Neutered', Colors.blue),
                  ],
                ),
                const SizedBox(height: 8),

                if (listing.description.isNotEmpty) ...[
                  Text(
                    listing.description,
                    style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                ],

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'By ${listing.sellerName}',
                      style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12),
                    ),
                    if (!isMyListing)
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

  Widget _photoPlaceholder() => Container(
        width: double.infinity,
        height: 200,
        color: const Color(0xFF2D9E8A).withOpacity(0.1),
        child: const Center(
          child: Text('🐈', style: TextStyle(fontSize: 64)),
        ),
      );

  Widget _badge(String text, Color color) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Text(
          text,
          style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600),
        ),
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
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? const Color(0xFF2D9E8A)
                  : Colors.white,
              fontSize: 12,
              fontWeight: selected
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
        ),
      );

  Widget _emptyState(String title, String subtitle) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🐈', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                  fontSize: 18, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                  color: Colors.grey.shade500, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}