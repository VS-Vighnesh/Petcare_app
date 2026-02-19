import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/cat_listing_model.dart';

class BuyCatFormScreen extends StatefulWidget {
  final CatListingModel listing;
  final String buyerId;
  final String buyerName;
  const BuyCatFormScreen({
    super.key,
    required this.listing,
    required this.buyerId,
    required this.buyerName,
  });

  @override
  State<BuyCatFormScreen> createState() => _BuyCatFormScreenState();
}

class _BuyCatFormScreenState extends State<BuyCatFormScreen> {
  final _fullNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _occupationCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _homeTypeCtrl = TextEditingController();

  bool _hasOtherPets = false;
  bool _hasChildren = false;
  bool _agreedToWelfare = false;
  bool _agreedNoHarm = false;
  bool _agreedNoAbandon = false;
  bool _agreedVetCare = false;
  bool _agreedTruth = false;
  bool _loading = false;

  String? _homeType;
  String? _experience;

  bool get _allAgreed =>
      _agreedToWelfare &&
      _agreedNoHarm &&
      _agreedNoAbandon &&
      _agreedVetCare &&
      _agreedTruth;

  Future<void> _submit() async {
    if (_fullNameCtrl.text.isEmpty ||
        _phoneCtrl.text.isEmpty ||
        _addressCtrl.text.isEmpty ||
        _reasonCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please fill all required fields')));
      return;
    }
    if (!_allAgreed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Please agree to all the welfare conditions to proceed')));
      return;
    }

    setState(() => _loading = true);
    try {
      await FirebaseFirestore.instance
          .collection('cat_purchase_requests')
          .add({
        'listingId': widget.listing.id,
        'catName': widget.listing.catName,
        'catBreed': widget.listing.breed,
        'sellerId': widget.listing.sellerId,
        'sellerName': widget.listing.sellerName,
        'buyerId': widget.buyerId,
        'buyerName': widget.buyerName,
        'fullName': _fullNameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'occupation': _occupationCtrl.text.trim(),
        'homeType': _homeType ?? 'Not specified',
        'hasOtherPets': _hasOtherPets,
        'hasChildren': _hasChildren,
        'catExperience': _experience ?? 'None',
        'reasonForAdoption': _reasonCtrl.text.trim(),
        'agreedToWelfare': true,
        'status': 'pending', // 'pending' | 'approved' | 'rejected'
        'submittedAt': FieldValue.serverTimestamp(),
      });

      setState(() => _loading = false);
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎉', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              const Text(
                'Request Submitted!',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Your interest in ${widget.listing.catName} has been sent to ${widget.listing.sellerName}. They will contact you on the phone number provided.',
                style:
                    const TextStyle(color: Colors.grey, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D9E8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                onPressed: () {
                  Navigator.pop(context); // close dialog
                  Navigator.pop(context); // close form
                },
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _occupationCtrl.dispose();
    _reasonCtrl.dispose();
    _homeTypeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0E8),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const Expanded(
                  child: Text(
                    'Adoption Request Form',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ]),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 48),
                child: Text(
                  'For ${widget.listing.catName} (${widget.listing.breed})',
                  style: const TextStyle(
                      color: Color(0xFF2D9E8A),
                      fontWeight: FontWeight.w600,
                      fontSize: 14),
                ),
              ),
              const SizedBox(height: 20),

              // Info card
              _infoCard(),
              const SizedBox(height: 20),

              // --- Section 1: Personal Info ---
              _sectionHeader('1. Personal Information', Icons.person),
              const SizedBox(height: 12),

              _label('Full Name *'),
              _field(_fullNameCtrl, 'Your full legal name'),
              const SizedBox(height: 12),

              _label('Phone Number *'),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: _dec('e.g. +91 9876543210'),
              ),
              const SizedBox(height: 12),

              _label('Full Address *'),
              TextField(
                controller: _addressCtrl,
                maxLines: 3,
                decoration: _dec(
                    'House/Flat no, Street, City, State, PIN code'),
              ),
              const SizedBox(height: 12),

              _label('Occupation'),
              _field(_occupationCtrl, 'e.g. Software Engineer, Teacher...'),
              const SizedBox(height: 20),

              // --- Section 2: Living Situation ---
              _sectionHeader('2. Living Situation', Icons.home),
              const SizedBox(height: 12),

              _label('Home Type'),
              DropdownButtonFormField<String>(
                value: _homeType,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                hint: const Text('Select home type'),
                items: const [
                  DropdownMenuItem(
                      value: 'Apartment', child: Text('Apartment')),
                  DropdownMenuItem(
                      value: 'Independent House',
                      child: Text('Independent House')),
                  DropdownMenuItem(
                      value: 'Villa', child: Text('Villa')),
                  DropdownMenuItem(
                      value: 'Shared accommodation',
                      child: Text('Shared accommodation')),
                ],
                onChanged: (v) => setState(() => _homeType = v),
              ),
              const SizedBox(height: 12),

              _checkboxRow(
                'I have other pets at home',
                _hasOtherPets,
                (v) => setState(() => _hasOtherPets = v ?? false),
              ),
              const SizedBox(height: 8),
              _checkboxRow(
                'I have children (under 12) at home',
                _hasChildren,
                (v) => setState(() => _hasChildren = v ?? false),
              ),
              const SizedBox(height: 20),

              // --- Section 3: Experience ---
              _sectionHeader('3. Cat Experience', Icons.star),
              const SizedBox(height: 12),

              _label('Previous Cat Experience'),
              DropdownButtonFormField<String>(
                value: _experience,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                hint: const Text('Select experience level'),
                items: const [
                  DropdownMenuItem(
                      value: 'None',
                      child: Text('None – First time owner')),
                  DropdownMenuItem(
                      value: 'Some',
                      child: Text('Some – Had cats before')),
                  DropdownMenuItem(
                      value: 'Experienced',
                      child: Text('Experienced – Currently own cats')),
                ],
                onChanged: (v) => setState(() => _experience = v),
              ),
              const SizedBox(height: 12),

              _label('Why do you want to adopt this cat? *'),
              TextField(
                controller: _reasonCtrl,
                maxLines: 4,
                decoration: _dec(
                    'Tell the seller why you\'re the perfect match for this cat...'),
              ),
              const SizedBox(height: 24),

              // --- Section 4: Welfare Agreement ---
              _sectionHeader(
                  '4. Animal Welfare Agreement', Icons.verified_user),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.orange.shade800, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Please carefully read and agree to all the following conditions. This helps ensure every cat goes to a safe, loving home.',
                        style: TextStyle(
                            color: Colors.orange.shade900,
                            fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              _agreementRow(
                icon: Icons.favorite,
                iconColor: Colors.red,
                title: 'Animal Welfare',
                subtitle:
                    'I will provide proper food, clean water, shelter, and regular veterinary care for this cat.',
                value: _agreedToWelfare,
                onChanged: (v) =>
                    setState(() => _agreedToWelfare = v ?? false),
              ),
              const SizedBox(height: 10),
              _agreementRow(
                icon: Icons.block,
                iconColor: Colors.orange,
                title: 'No Harm or Cruelty',
                subtitle:
                    'I will never physically harm, abuse, torture, use for fighting, or subject this cat to any form of cruelty. I understand this is both illegal and morally wrong.',
                value: _agreedNoHarm,
                onChanged: (v) =>
                    setState(() => _agreedNoHarm = v ?? false),
              ),
              const SizedBox(height: 10),
              _agreementRow(
                icon: Icons.home,
                iconColor: Colors.blue,
                title: 'No Abandonment',
                subtitle:
                    'I will not abandon this cat. If I am ever unable to care for them, I will responsibly rehome them or surrender to an animal shelter — never abandon on the street.',
                value: _agreedNoAbandon,
                onChanged: (v) =>
                    setState(() => _agreedNoAbandon = v ?? false),
              ),
              const SizedBox(height: 10),
              _agreementRow(
                icon: Icons.medical_services,
                iconColor: const Color(0xFF2D9E8A),
                title: 'Veterinary Care',
                subtitle:
                    'I will take this cat to a licensed veterinarian for routine check-ups, vaccinations, and medical treatment when needed.',
                value: _agreedVetCare,
                onChanged: (v) =>
                    setState(() => _agreedVetCare = v ?? false),
              ),
              const SizedBox(height: 10),
              _agreementRow(
                icon: Icons.gavel,
                iconColor: Colors.purple,
                title: 'Truthful Information',
                subtitle:
                    'All information I have provided in this form is accurate and truthful. I understand that providing false information may result in the cancellation of this adoption.',
                value: _agreedTruth,
                onChanged: (v) =>
                    setState(() => _agreedTruth = v ?? false),
              ),
              const SizedBox(height: 28),

              // Submit
              if (!_allAgreed)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: const Row(children: [
                    Icon(Icons.warning_amber,
                        color: Colors.red, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Please agree to all welfare conditions above',
                        style: TextStyle(
                            color: Colors.red, fontSize: 13),
                      ),
                    ),
                  ]),
                ),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _allAgreed
                        ? const Color(0xFF2D9E8A)
                        : Colors.grey,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed:
                      (_loading || !_allAgreed) ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5))
                      : const Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send),
                            SizedBox(width: 8),
                            Text('Submit Request',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight:
                                        FontWeight.bold)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF2D9E8A).withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: const Color(0xFF2D9E8A).withOpacity(0.3)),
        ),
        child: Row(children: [
          widget.listing.photoUrl.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    widget.listing.photoUrl,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Text('🐈', style: TextStyle(fontSize: 40)),
                  ),
                )
              : const Text('🐈', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.listing.catName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                Text(
                  '${widget.listing.breed} • ${widget.listing.gender} • ${widget.listing.age} months',
                  style: const TextStyle(
                      color: Colors.grey, fontSize: 13),
                ),
                Text(
                  '₹${const _IndianNumberFormat('#,##,###').format(widget.listing.price)}',
                  style: const TextStyle(
                      color: Color(0xFF2D9E8A),
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ]),
      );

  Widget _sectionHeader(String title, IconData icon) => Row(children: [
        Icon(icon, color: const Color(0xFF2D9E8A), size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D9E8A)),
        ),
      ]);

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t,
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 13)),
      );

  Widget _field(TextEditingController ctrl, String hint) => TextField(
        controller: ctrl,
        decoration: _dec(hint),
      );

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: Color(0xFF2D9E8A), width: 2),
        ),
      );

  Widget _checkboxRow(
          String label, bool value, ValueChanged<bool?> onChanged) =>
      Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style:
                      const TextStyle(fontWeight: FontWeight.w500))),
          Checkbox(
            value: value,
            activeColor: const Color(0xFF2D9E8A),
            onChanged: onChanged,
          ),
        ]),
      );

  Widget _agreementRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: value ? iconColor.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value
                ? iconColor.withOpacity(0.4)
                : Colors.grey.shade200,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12,
                          height: 1.4)),
                ],
              ),
            ),
            Checkbox(
              value: value,
              activeColor: iconColor,
              onChanged: onChanged,
            ),
          ],
        ),
      );
}

class _IndianNumberFormat {
  final String pattern;
  const _IndianNumberFormat(this.pattern);
  String format(double number) {
    // Simple Indian number formatting
    final str = number.toStringAsFixed(0);
    if (str.length <= 3) return str;
    final last3 = str.substring(str.length - 3);
    final remaining = str.substring(0, str.length - 3);
    final buffer = StringBuffer();
    for (int i = 0; i < remaining.length; i++) {
      if (i > 0 && (remaining.length - i) % 2 == 0) buffer.write(',');
      buffer.write(remaining[i]);
    }
    return '${buffer.toString()},$last3';
  }
}