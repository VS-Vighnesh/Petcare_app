import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/cat_listing_model.dart';

/// MockPaymentScreen
/// ─────────────────
/// A fully visual demo payment screen for BSc project purposes.
/// No real money is charged. Simulates a realistic payment flow:
///   Card entry → Processing animation → Success/Failure screen
/// All transactions are recorded in Firestore under 'transactions'.

class MockPaymentScreen extends StatefulWidget {
  final CatListingModel listing;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;

  const MockPaymentScreen({
    super.key,
    required this.listing,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
  });

  @override
  State<MockPaymentScreen> createState() => _MockPaymentScreenState();
}

class _MockPaymentScreenState extends State<MockPaymentScreen>
    with TickerProviderStateMixin {
  // ── Form Controllers ───────────────────────────────────────────
  final _cardNumberCtrl = TextEditingController();
  final _cardNameCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // ── UI State ───────────────────────────────────────────────────
  bool _obscureCvv = true;
  String _selectedPaymentMethod = 'card'; // 'card' | 'upi'
  final _upiCtrl = TextEditingController();

  // ── Payment Flow State ─────────────────────────────────────────
  _PaymentState _paymentState = _PaymentState.form;

  // ── Animations ─────────────────────────────────────────────────
  late AnimationController _cardFlipController;
  late AnimationController _pulseController;
  late AnimationController _successController;
  late Animation<double> _cardFlip;
  late Animation<double> _pulse;
  late Animation<double> _successScale;
  late Animation<double> _successFade;

  bool _showingBack = false; // card flip state

  @override
  void initState() {
    super.initState();

    _cardFlipController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _cardFlip = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _cardFlipController, curve: Curves.easeInOut),
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _successController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _successScale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _successController, curve: Curves.elasticOut),
    );
    _successFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _successController, curve: Curves.easeIn),
    );

    // Flip card to back when CVV field is focused
    _cvvCtrl.addListener(() {
      if (_cvvCtrl.text.isNotEmpty && !_showingBack) {
        _showingBack = true;
        _cardFlipController.forward();
      } else if (_cvvCtrl.text.isEmpty && _showingBack) {
        _showingBack = false;
        _cardFlipController.reverse();
      }
    });
  }

  @override
  void dispose() {
    _cardFlipController.dispose();
    _pulseController.dispose();
    _successController.dispose();
    _cardNumberCtrl.dispose();
    _cardNameCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  // ── Format card number with spaces ────────────────────────────
  String get _formattedCard {
    final raw = _cardNumberCtrl.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (int i = 0; i < raw.length && i < 16; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(raw[i]);
    }
    return buffer.toString();
  }

  String get _displayCard {
    final raw = _cardNumberCtrl.text.replaceAll(' ', '');
    if (raw.isEmpty) return '•••• •••• •••• ••••';
    final padded = raw.padRight(16, '•');
    final buffer = StringBuffer();
    for (int i = 0; i < 16; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(padded[i]);
    }
    return buffer.toString();
  }

  // ── Detect card network from first digit ──────────────────────
  String get _cardNetwork {
    final num = _cardNumberCtrl.text.replaceAll(' ', '');
    if (num.startsWith('4')) return 'VISA';
    if (num.startsWith('5')) return 'MASTERCARD';
    if (num.startsWith('6')) return 'RUPAY';
    if (num.startsWith('3')) return 'AMEX';
    return '';
  }

  Color get _cardNetworkColor {
    switch (_cardNetwork) {
      case 'VISA': return const Color(0xFF1A1F71);
      case 'MASTERCARD': return const Color(0xFFEB001B);
      case 'RUPAY': return const Color(0xFF097F3B);
      default: return const Color(0xFF2D9E8A);
    }
  }

  // ── Process payment ───────────────────────────────────────────
  Future<void> _processPayment() async {
    if (_selectedPaymentMethod == 'card') {
      if (!_formKey.currentState!.validate()) return;
    } else {
      if (_upiCtrl.text.isEmpty || !_upiCtrl.text.contains('@')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid UPI ID')),
        );
        return;
      }
    }

    setState(() => _paymentState = _PaymentState.processing);

    // Simulate processing delay (2–3 seconds)
    await Future.delayed(const Duration(seconds: 3));

    try {
      // Record transaction in Firestore
      await FirebaseFirestore.instance.collection('transactions').add({
        'listingId': widget.listing.id,
        'catName': widget.listing.catName,
        'catBreed': widget.listing.breed,
        'buyerId': widget.buyerId,
        'buyerName': widget.buyerName,
        'buyerPhone': widget.buyerPhone,
        'sellerId': widget.listing.sellerId,
        'sellerName': widget.listing.sellerName,
        'amountRupees': widget.listing.price,
        'paymentMethod': _selectedPaymentMethod,
        // Store only last 4 digits for safety (even though it's mock)
        'cardLast4': _selectedPaymentMethod == 'card'
            ? _cardNumberCtrl.text.replaceAll(' ', '').length >= 4
                ? _cardNumberCtrl.text
                    .replaceAll(' ', '')
                    .substring(_cardNumberCtrl.text.replaceAll(' ', '').length - 4)
                : '****'
            : null,
        'upiId': _selectedPaymentMethod == 'upi' ? _upiCtrl.text.trim() : null,
        'status': 'paid',
        'transactionId': _generateTransactionId(),
        'paidAt': FieldValue.serverTimestamp(),
        'isDemo': true, // flag so everyone knows this is mock
      });

      // Mark the listing as sold
      await FirebaseFirestore.instance
          .collection('cat_listings')
          .doc(widget.listing.id)
          .update({
        'isAvailable': false,
        'soldTo': widget.buyerId,
        'soldAt': FieldValue.serverTimestamp(),
      });

      setState(() => _paymentState = _PaymentState.success);
      _successController.forward();
    } catch (e) {
      setState(() => _paymentState = _PaymentState.failed);
      _successController.forward();
    }
  }

  String _generateTransactionId() {
    final now = DateTime.now();
    return 'PF${now.millisecondsSinceEpoch}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F3),
      body: SafeArea(
        child: switch (_paymentState) {
          _PaymentState.form     => _buildForm(),
          _PaymentState.processing => _buildProcessing(),
          _PaymentState.success  => _buildSuccess(),
          _PaymentState.failed   => _buildFailed(),
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // FORM STATE
  // ══════════════════════════════════════════════════════════════
  Widget _buildForm() {
    return Column(
      children: [
        // ── Header ──────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Color(0xFF2D9E8A),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    'Secure Payment',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(children: [
                      Icon(Icons.lock, color: Colors.white, size: 13),
                      SizedBox(width: 4),
                      Text('SSL Secured',
                          style: TextStyle(
                              color: Colors.white, fontSize: 11)),
                    ]),
                  ),
                ],
              ),

              // Order summary bar
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Text('🐈', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.listing.catName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${widget.listing.breed} • ${widget.listing.gender}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${_formatAmount(widget.listing.price)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Payment method tabs ────────────────────────
                  _buildMethodTabs(),
                  const SizedBox(height: 20),

                  if (_selectedPaymentMethod == 'card') ...[
                    // ── Animated card preview ──────────────────
                    _buildCardPreview(),
                    const SizedBox(height: 24),

                    // ── Card fields ────────────────────────────
                    _buildCardFields(),
                  ] else ...[
                    // ── UPI ────────────────────────────────────
                    _buildUpiSection(),
                  ],

                  const SizedBox(height: 28),

                  // ── Pay button ─────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2D9E8A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                      ),
                      onPressed: _processPayment,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.lock, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Pay ₹${_formatAmount(widget.listing.price)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Security badges ────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _securityBadge(Icons.verified_user, '256-bit SSL'),
                      const SizedBox(width: 16),
                      _securityBadge(Icons.security, 'PCI DSS'),
                      const SizedBox(width: 16),
                      _securityBadge(Icons.shield, 'Secure'),
                    ],
                  ),

                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      '🔒 Demo mode — no real money charged',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMethodTabs() {
    return Row(children: [
      _methodTab('card', Icons.credit_card, 'Card'),
      const SizedBox(width: 10),
      _methodTab('upi', Icons.account_balance, 'UPI'),
    ]);
  }

  Widget _methodTab(String key, IconData icon, String label) {
    final selected = _selectedPaymentMethod == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPaymentMethod = key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF2D9E8A) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? const Color(0xFF2D9E8A)
                  : Colors.grey.shade300,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: const Color(0xFF2D9E8A).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  color: selected ? Colors.white : Colors.grey,
                  size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Animated card preview (flips to show CVV on back) ─────────
  Widget _buildCardPreview() {
    return AnimatedBuilder(
      animation: _cardFlip,
      builder: (context, child) {
        final angle = _cardFlip.value * 3.14159;
        final showFront = angle < 1.5708; // pi/2

        return Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle),
          alignment: Alignment.center,
          child: showFront ? _cardFront() : _cardBack(),
        );
      },
    );
  }

  Widget _cardFront() {
    return Container(
      width: double.infinity,
      height: 190,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1A3C5E),
            const Color(0xFF2D9E8A),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2D9E8A).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background pattern circles
          Positioned(
            top: -30, right: -30,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.07),
              ),
            ),
          ),
          Positioned(
            bottom: -40, left: -20,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Chip
                    Container(
                      width: 44,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4AF37),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Center(
                        child: Icon(Icons.credit_card,
                            color: Colors.brown, size: 18),
                      ),
                    ),
                    // Network badge
                    if (_cardNetwork.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _cardNetwork,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                  ],
                ),

                const Spacer(),

                // Card number
                Text(
                  _displayCard,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CARD HOLDER',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 9,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _cardNameCtrl.text.isEmpty
                              ? 'YOUR NAME'
                              : _cardNameCtrl.text.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EXPIRES',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 9,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _expiryCtrl.text.isEmpty
                              ? 'MM/YY'
                              : _expiryCtrl.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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

  Widget _cardBack() {
    return Transform(
      transform: Matrix4.identity()..rotateY(3.14159),
      alignment: Alignment.center,
      child: Container(
        width: double.infinity,
        height: 190,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A3C5E), Color(0xFF2D9E8A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2D9E8A).withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 28),
            // Magnetic stripe
            Container(
              height: 44,
              color: Colors.black87,
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 36,
                      color: Colors.white.withOpacity(0.3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 60,
                    height: 36,
                    color: Colors.white,
                    child: Center(
                      child: Text(
                        _cvvCtrl.text.isEmpty
                            ? '•••'
                            : _cvvCtrl.text,
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'CVV',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Card Number'),
        TextFormField(
          controller: _cardNumberCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            _CardNumberFormatter(),
          ],
          maxLength: 19, // 16 digits + 3 spaces
          decoration: _inputDec(
            hint: '1234 5678 9012 3456',
            icon: Icons.credit_card,
            counter: false,
          ),
          onChanged: (_) => setState(() {}),
          validator: (v) {
            final digits = (v ?? '').replaceAll(' ', '');
            if (digits.length < 16) return 'Enter valid 16-digit card number';
            return null;
          },
        ),
        const SizedBox(height: 14),

        _fieldLabel('Cardholder Name'),
        TextFormField(
          controller: _cardNameCtrl,
          textCapitalization: TextCapitalization.characters,
          decoration: _inputDec(
            hint: 'Name as on card',
            icon: Icons.person_outline,
          ),
          onChanged: (_) => setState(() {}),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Enter cardholder name' : null,
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Expiry'),
                  TextFormField(
                    controller: _expiryCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ExpiryFormatter(),
                    ],
                    maxLength: 5,
                    decoration: _inputDec(
                      hint: 'MM/YY',
                      icon: Icons.calendar_today,
                      counter: false,
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.length < 5) {
                        return 'Invalid expiry';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('CVV'),
                  TextFormField(
                    controller: _cvvCtrl,
                    keyboardType: TextInputType.number,
                    obscureText: _obscureCvv,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    maxLength: 3,
                    decoration: InputDecoration(
                      hintText: '•••',
                      counterText: '',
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
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFF2D9E8A), width: 2),
                      ),
                      prefixIcon: const Icon(Icons.lock_outline,
                          color: Color(0xFF2D9E8A)),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureCvv
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 18,
                          color: Colors.grey,
                        ),
                        onPressed: () =>
                            setState(() => _obscureCvv = !_obscureCvv),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.length < 3) return 'Invalid CVV';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUpiSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // UPI apps row
        const Text('Popular UPI Apps',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _upiAppTile('GPay', '🟢'),
            _upiAppTile('PhonePe', '🟣'),
            _upiAppTile('Paytm', '🔵'),
            _upiAppTile('BHIM', '🟠'),
          ],
        ),
        const SizedBox(height: 20),

        _fieldLabel('UPI ID'),
        TextField(
          controller: _upiCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: _inputDec(
            hint: 'yourname@upi',
            icon: Icons.account_balance,
          ),
        ),
        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Row(children: [
            Icon(Icons.info_outline, color: Colors.blue.shade700, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Enter your UPI ID (e.g. name@okaxis, name@paytm)',
                style: TextStyle(
                    color: Colors.blue.shade800, fontSize: 12),
              ),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _upiAppTile(String name, String emoji) {
    return Column(children: [
      Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
            child: Text(emoji, style: const TextStyle(fontSize: 28))),
      ),
      const SizedBox(height: 6),
      Text(name,
          style: const TextStyle(fontSize: 11, color: Colors.grey)),
    ]);
  }

  // ══════════════════════════════════════════════════════════════
  // PROCESSING STATE
  // ══════════════════════════════════════════════════════════════
  Widget _buildProcessing() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Pulsing logo circle
          ScaleTransition(
            scale: _pulse,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2D9E8A).withOpacity(0.1),
                border: Border.all(
                    color: const Color(0xFF2D9E8A), width: 2),
              ),
              child: const Center(
                child: Text('🐈', style: TextStyle(fontSize: 48)),
              ),
            ),
          ),
          const SizedBox(height: 32),

          const Text(
            'Processing Payment...',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Please do not close or refresh',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 32),

          // Animated progress steps
          _ProcessingSteps(),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // SUCCESS STATE
  // ══════════════════════════════════════════════════════════════
  Widget _buildSuccess() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: FadeTransition(
          opacity: _successFade,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Success circle
              ScaleTransition(
                scale: _successScale,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF2D9E8A),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 64,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              const Text(
                'Payment Successful! 🎉',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              Text(
                '₹${_formatAmount(widget.listing.price)} paid for ${widget.listing.catName}',
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 15),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'The seller ${widget.listing.sellerName} will contact you soon.',
                style: TextStyle(
                    color: Colors.grey.shade500, fontSize: 13),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 28),

              // Transaction card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(children: [
                  _txnRow('Cat', widget.listing.catName),
                  const Divider(height: 20),
                  _txnRow('Breed', widget.listing.breed),
                  const Divider(height: 20),
                  _txnRow('Amount',
                      '₹${_formatAmount(widget.listing.price)}'),
                  const Divider(height: 20),
                  _txnRow('Method',
                      _selectedPaymentMethod == 'card' ? 'Card' : 'UPI'),
                  const Divider(height: 20),
                  _txnRow('Status', '✅ Paid'),
                  const Divider(height: 20),
                  _txnRow('Date',
                      DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())),
                ]),
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D9E8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    // Pop back to marketplace (pop 2 screens: payment + buy form)
                    Navigator.of(context)
                      ..pop()
                      ..pop()
                      ..pop();
                  },
                  child: const Text('Back to Marketplace',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // FAILED STATE
  // ══════════════════════════════════════════════════════════════
  Widget _buildFailed() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: FadeTransition(
          opacity: _successFade,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _successScale,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.red,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 64,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              const Text(
                'Payment Failed',
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'Something went wrong. Please try again.',
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 15),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D9E8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => setState(() {
                    _paymentState = _PaymentState.form;
                    _successController.reset();
                  }),
                  child: const Text('Try Again',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.grey)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────
  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 13)),
      );

  InputDecoration _inputDec({
    required String hint,
    required IconData icon,
    bool counter = true,
  }) =>
      InputDecoration(
        hintText: hint,
        counterText: counter ? null : '',
        filled: true,
        fillColor: Colors.white,
        prefixIcon: Icon(icon, color: const Color(0xFF2D9E8A), size: 20),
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
          borderSide:
              const BorderSide(color: Color(0xFF2D9E8A), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
      );

  Widget _securityBadge(IconData icon, String label) => Row(children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 4),
        Text(label,
            style:
                TextStyle(fontSize: 11, color: Colors.grey.shade500)),
      ]);

  Widget _txnRow(String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: Colors.grey, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      );

  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      final str = amount.toStringAsFixed(0);
      // Indian format: 1,00,000
      if (str.length <= 3) return str;
      final last3 = str.substring(str.length - 3);
      final rest = str.substring(0, str.length - 3);
      final buf = StringBuffer();
      for (int i = 0; i < rest.length; i++) {
        if (i > 0 && (rest.length - i) % 2 == 0) buf.write(',');
        buf.write(rest[i]);
      }
      return '${buf.toString()},$last3';
    }
    return amount.toStringAsFixed(0);
  }
}

// ── Processing steps widget ────────────────────────────────────
class _ProcessingSteps extends StatefulWidget {
  @override
  State<_ProcessingSteps> createState() => _ProcessingStepsState();
}

class _ProcessingStepsState extends State<_ProcessingSteps> {
  int _currentStep = 0;
  Timer? _timer;

  final _steps = [
    'Verifying card details...',
    'Connecting to bank...',
    'Authorizing payment...',
    'Completing transaction...',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 700), (t) {
      if (!mounted) return;
      setState(() {
        if (_currentStep < _steps.length - 1) _currentStep++;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Column(
        children: List.generate(_steps.length, (i) {
          final done = i < _currentStep;
          final active = i == _currentStep;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: done
                  ? const Color(0xFF2D9E8A).withOpacity(0.1)
                  : active
                      ? Colors.white
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: done
                    ? const Color(0xFF2D9E8A)
                    : active
                        ? Colors.grey.shade300
                        : Colors.transparent,
              ),
            ),
            child: Row(children: [
              SizedBox(
                width: 20,
                height: 20,
                child: done
                    ? const Icon(Icons.check_circle,
                        color: Color(0xFF2D9E8A), size: 20)
                    : active
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF2D9E8A),
                            ),
                          )
                        : Icon(Icons.circle_outlined,
                            color: Colors.grey.shade300, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                _steps[i],
                style: TextStyle(
                  color: done
                      ? const Color(0xFF2D9E8A)
                      : active
                          ? Colors.black87
                          : Colors.grey.shade400,
                  fontSize: 13,
                  fontWeight:
                      active ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ]),
          );
        }),
      ),
    );
  }
}

// ── Payment state enum ─────────────────────────────────────────
enum _PaymentState { form, processing, success, failed }

// ── Card number formatter (adds spaces every 4 digits) ─────────
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length && i < 16; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final str = buffer.toString();
    return TextEditingValue(
      text: str,
      selection: TextSelection.collapsed(offset: str.length),
    );
  }
}

// ── Expiry formatter (MM/YY) ───────────────────────────────────
class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll('/', '');
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length && i < 4; i++) {
      if (i == 2) buffer.write('/');
      buffer.write(digits[i]);
    }
    final str = buffer.toString();
    return TextEditingValue(
      text: str,
      selection: TextSelection.collapsed(offset: str.length),
    );
  }
}