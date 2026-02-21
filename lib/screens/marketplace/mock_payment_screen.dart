import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/cat_listing_model.dart';

/// MockPaymentScreen — BUYER ONLY
/// ────────────────────────────────
/// Launched from MyRequestsScreen after the seller accepts a request.
/// The buyer fills in card / UPI details and completes the mock payment.
///
/// On success:
///  1. Creates a 'transactions' document
///  2. Marks cat_listings as sold (isAvailable: false)
///  3. Updates cat_purchase_requests status to 'paid'

class MockPaymentScreen extends StatefulWidget {
  final CatListingModel listing;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String? purchaseRequestId; // links back to the request doc

  const MockPaymentScreen({
    super.key,
    required this.listing,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
    this.purchaseRequestId,
  });

  @override
  State<MockPaymentScreen> createState() => _MockPaymentScreenState();
}

class _MockPaymentScreenState extends State<MockPaymentScreen>
    with TickerProviderStateMixin {
  // Controllers
  final _cardNumberCtrl = TextEditingController();
  final _cardNameCtrl   = TextEditingController();
  final _expiryCtrl     = TextEditingController();
  final _cvvCtrl        = TextEditingController();
  final _upiCtrl        = TextEditingController();
  final _formKey        = GlobalKey<FormState>();

  bool _obscureCvv = true;
  String _method   = 'card'; // 'card' | 'upi'
  _PayState _state = _PayState.form;

  // Animations
  late AnimationController _flipCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _resultCtrl;
  late Animation<double> _flip;
  late Animation<double> _pulse;
  late Animation<double> _resultScale;
  late Animation<double> _resultFade;
  bool _showingBack = false;

  @override
  void initState() {
    super.initState();

    _flipCtrl = AnimationController(
        duration: const Duration(milliseconds: 400), vsync: this);
    _flip = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _flipCtrl, curve: Curves.easeInOut));

    _pulseCtrl = AnimationController(
        duration: const Duration(milliseconds: 900), vsync: this)
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.95, end: 1.05).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _resultCtrl = AnimationController(
        duration: const Duration(milliseconds: 700), vsync: this);
    _resultScale = Tween<double>(begin: 0.4, end: 1.0).animate(
        CurvedAnimation(parent: _resultCtrl, curve: Curves.elasticOut));
    _resultFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _resultCtrl, curve: Curves.easeIn));

    _cvvCtrl.addListener(() {
      if (_cvvCtrl.text.isNotEmpty && !_showingBack) {
        _showingBack = true;
        _flipCtrl.forward();
      } else if (_cvvCtrl.text.isEmpty && _showingBack) {
        _showingBack = false;
        _flipCtrl.reverse();
      }
    });
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    _pulseCtrl.dispose();
    _resultCtrl.dispose();
    _cardNumberCtrl.dispose();
    _cardNameCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  // ── Card display helpers ─────────────────────────────────────
  String get _displayCard {
    final raw = _cardNumberCtrl.text.replaceAll(' ', '');
    if (raw.isEmpty) return '•••• •••• •••• ••••';
    final padded = raw.padRight(16, '•');
    final buf = StringBuffer();
    for (int i = 0; i < 16; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(padded[i]);
    }
    return buf.toString();
  }

  String get _cardNetwork {
    final n = _cardNumberCtrl.text.replaceAll(' ', '');
    if (n.startsWith('4')) return 'VISA';
    if (n.startsWith('5')) return 'MASTERCARD';
    if (n.startsWith('6')) return 'RUPAY';
    if (n.startsWith('3')) return 'AMEX';
    return '';
  }

  Color get _networkColor {
    switch (_cardNetwork) {
      case 'VISA':       return const Color(0xFF1A1F71);
      case 'MASTERCARD': return const Color(0xFFEB001B);
      case 'RUPAY':      return const Color(0xFF097F3B);
      default:           return const Color(0xFF2D9E8A);
    }
  }

  // ── Process payment ──────────────────────────────────────────
  Future<void> _pay() async {
    if (_method == 'card') {
      if (!_formKey.currentState!.validate()) return;
    } else {
      if (_upiCtrl.text.isEmpty || !_upiCtrl.text.contains('@')) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Enter a valid UPI ID')));
        return;
      }
    }

    setState(() => _state = _PayState.processing);
    await Future.delayed(const Duration(seconds: 3));

    // This is a MOCK payment — it always succeeds.
    // Firestore writes are best-effort; failures are logged but do NOT
    // cause the payment to show as failed.
    final txnId = 'PF${DateTime.now().millisecondsSinceEpoch}';

    final cardDigits = _cardNumberCtrl.text.replaceAll(' ', '');
    final cardLast4 = cardDigits.length >= 4
        ? cardDigits.substring(cardDigits.length - 4)
        : '****';

    // 1. Create transaction record (best-effort)
    try {
      await FirebaseFirestore.instance.collection('transactions').add({
        'listingId':      widget.listing.id,
        'catName':        widget.listing.catName,
        'catBreed':       widget.listing.breed,
        'buyerId':        widget.buyerId,
        'buyerName':      widget.buyerName,
        'buyerPhone':     widget.buyerPhone,
        'sellerId':       widget.listing.sellerId,
        'sellerName':     widget.listing.sellerName,
        'amountRupees':   widget.listing.price,
        'paymentMethod':  _method,
        'cardLast4':      _method == 'card' ? cardLast4 : null,
        'upiId':          _method == 'upi' ? _upiCtrl.text.trim() : null,
        'status':         'paid',
        'transactionId':  txnId,
        'paidAt':         FieldValue.serverTimestamp(),
        'isDemo':         true,
        if (widget.purchaseRequestId != null)
          'purchaseRequestId': widget.purchaseRequestId,
      });
    } catch (e) {
      debugPrint('[MockPayment] transaction write failed (non-fatal): $e');
    }

    // 2. Mark listing as sold (best-effort)
    if (widget.listing.id.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('cat_listings')
            .doc(widget.listing.id)
            .update({
          'isAvailable': false,
          'soldTo':      widget.buyerId,
          'soldAt':      FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('[MockPayment] listing update failed (non-fatal): $e');
      }
    }

    // 3. Mark the purchase request as paid — CRITICAL: retry once on failure
    // This drives the buyer's StreamBuilder to flip from "Pay Now" → "Payment Complete"
    // and the seller's tab to flip from "Waiting" → "Payment Received"
    if (widget.purchaseRequestId != null &&
        widget.purchaseRequestId!.isNotEmpty) {
      bool requestUpdated = false;
      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          await FirebaseFirestore.instance
              .collection('cat_purchase_requests')
              .doc(widget.purchaseRequestId!)
              .update({
            'status':        'paid',
            'transactionId': txnId,
            'paidAt':        FieldValue.serverTimestamp(),
          });
          requestUpdated = true;
          break;
        } catch (e) {
          debugPrint('[MockPayment] request update attempt $attempt failed: $e');
          if (attempt < 2) await Future.delayed(const Duration(seconds: 1));
        }
      }
      if (!requestUpdated) {
        debugPrint('[MockPayment] WARNING: Could not update request status to paid after 3 attempts');
      }
    }

    // 4. Save to buyer purchase history (best-effort)
    try {
      await FirebaseFirestore.instance.collection('purchase_history').add({
        'userId':         widget.buyerId,
        'role':           'buyer',
        'listingId':      widget.listing.id,
        'catName':        widget.listing.catName,
        'catBreed':       widget.listing.breed,
        'catGender':      widget.listing.gender,
        'price':          widget.listing.price,
        'sellerId':       widget.listing.sellerId,
        'sellerName':     widget.listing.sellerName,
        'paymentMethod':  _method,
        'transactionId':  txnId,
        'completedAt':    FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[MockPayment] buyer history write failed (non-fatal): $e');
    }

    // 5. Save to seller sale history (best-effort)
    try {
      await FirebaseFirestore.instance.collection('purchase_history').add({
        'userId':         widget.listing.sellerId,
        'role':           'seller',
        'listingId':      widget.listing.id,
        'catName':        widget.listing.catName,
        'catBreed':       widget.listing.breed,
        'catGender':      widget.listing.gender,
        'price':          widget.listing.price,
        'buyerId':        widget.buyerId,
        'buyerName':      widget.buyerName,
        'paymentMethod':  _method,
        'transactionId':  txnId,
        'completedAt':    FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[MockPayment] seller history write failed (non-fatal): $e');
    }

    // Always show success for a mock payment
    if (mounted) {
      setState(() => _state = _PayState.success);
      _resultCtrl.forward();
    }
  }

  // ── Build ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F3),
      body: SafeArea(
        child: switch (_state) {
          _PayState.form       => _buildForm(),
          _PayState.processing => _buildProcessing(),
          _PayState.success    => _buildSuccess(),
          _PayState.failed     => _buildFailed(),
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // FORM
  // ══════════════════════════════════════════════════════════════
  Widget _buildForm() {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Color(0xFF2D9E8A),
            borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const Text('Secure Payment',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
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
              ]),
              // Order summary
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  const Text('🐈', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.listing.catName,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15)),
                        Text(
                            '${widget.listing.breed} • ${widget.listing.gender}',
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12)),
                      ],
                    ),
                  ),
                  Text('₹${_fmt(widget.listing.price)}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20)),
                ]),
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
                  // Payment method tabs
                  Row(children: [
                    _methodTab('card', Icons.credit_card, 'Card'),
                    const SizedBox(width: 10),
                    _methodTab('upi', Icons.account_balance, 'UPI'),
                  ]),
                  const SizedBox(height: 20),

                  if (_method == 'card') ...[
                    _buildCardPreview(),
                    const SizedBox(height: 24),
                    _buildCardFields(),
                  ] else
                    _buildUpi(),

                  const SizedBox(height: 28),

                  // Pay button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2D9E8A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(16)),
                        elevation: 4,
                      ),
                      onPressed: _pay,
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.lock, size: 18),
                          const SizedBox(width: 8),
                          Text('Pay ₹${_fmt(widget.listing.price)}',
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _secBadge(Icons.verified_user, '256-bit SSL'),
                      const SizedBox(width: 16),
                      _secBadge(Icons.security, 'PCI DSS'),
                      const SizedBox(width: 16),
                      _secBadge(Icons.shield, 'Secure'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Text('🔒 Demo mode — no real money charged',
                        style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _methodTab(String key, IconData icon, String label) {
    final sel = _method == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _method = key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: sel ? const Color(0xFF2D9E8A) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: sel
                    ? const Color(0xFF2D9E8A)
                    : Colors.grey.shade300),
            boxShadow: sel
                ? [
                    BoxShadow(
                        color: const Color(0xFF2D9E8A)
                            .withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4))
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  color: sel ? Colors.white : Colors.grey,
                  size: 20),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: sel ? Colors.white : Colors.grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  // ── Animated card preview ────────────────────────────────────
  Widget _buildCardPreview() {
    return AnimatedBuilder(
      animation: _flip,
      builder: (_, __) {
        final angle = _flip.value * 3.14159;
        final front = angle < 1.5708;
        return Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle),
          alignment: Alignment.center,
          child: front ? _cardFront() : _cardBack(),
        );
      },
    );
  }

  Widget _cardFront() => AnimatedBuilder(
        animation: _cardNameCtrl,
        builder: (_, __) => Container(
          height: 200,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF2D9E8A),
                _networkColor.withOpacity(0.8)
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFF2D9E8A).withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 10))
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('🐾 Paw Friend Pay',
                      style: TextStyle(
                          color: Colors.white70, fontSize: 12)),
                  if (_cardNetwork.isNotEmpty)
                    Text(_cardNetwork,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                ],
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _cardNumberCtrl,
                builder: (_, __) => Text(_displayCard,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2)),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('CARD HOLDER',
                          style: TextStyle(
                              color: Colors.white60, fontSize: 9)),
                      Text(
                        _cardNameCtrl.text.isEmpty
                            ? 'YOUR NAME'
                            : _cardNameCtrl.text.toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('EXPIRES',
                          style: TextStyle(
                              color: Colors.white60, fontSize: 9)),
                      AnimatedBuilder(
                        animation: _expiryCtrl,
                        builder: (_, __) => Text(
                          _expiryCtrl.text.isEmpty
                              ? 'MM/YY'
                              : _expiryCtrl.text,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _cardBack() => Transform(
        transform: Matrix4.identity()..rotateY(3.14159),
        alignment: Alignment.center,
        child: Container(
          height: 200,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1a6b5e), Color(0xFF2D9E8A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(children: [
            const SizedBox(height: 30),
            Container(height: 40, color: Colors.black54),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(children: [
                Expanded(
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 12),
                    child: AnimatedBuilder(
                      animation: _cvvCtrl,
                      builder: (_, __) => Text(
                        _cvvCtrl.text.isEmpty
                            ? '•••'
                            : '•' * _cvvCtrl.text.length,
                        style: const TextStyle(
                            fontSize: 18, letterSpacing: 4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('CVV',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ]),
            ),
          ]),
        ),
      );

  Widget _buildCardFields() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Card Number'),
          TextFormField(
            controller: _cardNumberCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              _CardFormatter(),
            ],
            decoration:
                _dec(hint: '1234 5678 9012 3456', icon: Icons.credit_card),
            validator: (v) =>
                v == null || v.replaceAll(' ', '').length < 16
                    ? 'Enter a valid 16-digit card number'
                    : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          _label('Card Holder Name'),
          TextFormField(
            controller: _cardNameCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: _dec(hint: 'JOHN DOE', icon: Icons.person),
            validator: (v) => v == null || v.isEmpty
                ? 'Enter card holder name'
                : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Expiry (MM/YY)'),
                  TextFormField(
                    controller: _expiryCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ExpiryFormatter(),
                    ],
                    decoration:
                        _dec(hint: 'MM/YY', icon: Icons.date_range),
                    validator: (v) =>
                        v == null || v.length < 5
                            ? 'Enter valid expiry'
                            : null,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('CVV'),
                  TextFormField(
                    controller: _cvvCtrl,
                    keyboardType: TextInputType.number,
                    obscureText: _obscureCvv,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    decoration: _dec(hint: '•••', icon: Icons.lock)
                        .copyWith(
                      counterText: '',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureCvv
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 18,
                          color: Colors.grey,
                        ),
                        onPressed: () => setState(
                            () => _obscureCvv = !_obscureCvv),
                      ),
                    ),
                    validator: (v) =>
                        v == null || v.length < 3 ? 'Enter CVV' : null,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
          ]),
        ],
      );

  Widget _buildUpi() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(children: [
          const Text('🏦', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text('Pay via UPI',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 6),
          Text('Enter your UPI ID to complete payment',
              style: TextStyle(
                  color: Colors.grey.shade600, fontSize: 13)),
          const SizedBox(height: 20),
          _label('UPI ID'),
          TextField(
            controller: _upiCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: _dec(
                hint: 'yourname@upi',
                icon: Icons.account_balance_wallet),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: ['@okaxis', '@paytm', '@ybl', '@okhdfcbank']
                .map((s) => ActionChip(
                      label: Text(s,
                          style: const TextStyle(fontSize: 12)),
                      onPressed: () {
                        final pre =
                            _upiCtrl.text.split('@').first;
                        _upiCtrl.text = '$pre$s';
                      },
                      backgroundColor: const Color(0xFF2D9E8A)
                          .withOpacity(0.1),
                    ))
                .toList(),
          ),
        ]),
      );

  // ══════════════════════════════════════════════════════════════
  // PROCESSING
  // ══════════════════════════════════════════════════════════════
  Widget _buildProcessing() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _pulse,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color:
                      const Color(0xFF2D9E8A).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: CircularProgressIndicator(
                      color: Color(0xFF2D9E8A), strokeWidth: 4),
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Text('Processing Payment…',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Please do not close the app',
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 14)),
            const SizedBox(height: 32),
            _ProcessingSteps(),
          ],
        ),
      );

  // ══════════════════════════════════════════════════════════════
  // SUCCESS
  // ══════════════════════════════════════════════════════════════
  Widget _buildSuccess() => FadeTransition(
        opacity: _resultFade,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _resultScale,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: const BoxDecoration(
                        color: Color(0xFF2D9E8A),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded,
                        color: Colors.white, size: 60),
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Payment Successful! 🎉',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  '${widget.listing.catName} is now yours!\nEnjoy your new companion 🐾',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 32),

                // Summary card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4))
                    ],
                  ),
                  child: Column(children: [
                    _txnRow('Cat',
                        '${widget.listing.catName} (${widget.listing.breed})'),
                    const Divider(height: 20),
                    _txnRow('Amount',
                        '₹${_fmt(widget.listing.price)}'),
                    const SizedBox(height: 8),
                    _txnRow('Seller',
                        widget.listing.sellerName),
                    const SizedBox(height: 8),
                    _txnRow('Method',
                        _method == 'card' ? 'Card' : 'UPI'),
                    const SizedBox(height: 8),
                    _txnRow(
                        'Date',
                        DateFormat('MMM d, y • h:mm a')
                            .format(DateTime.now())),
                  ]),
                ),

                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: Colors.orange.shade200),
                  ),
                  child: Row(children: [
                    Icon(Icons.info_outline,
                        color: Colors.orange.shade700, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          'This is a demo transaction. No real money was charged.',
                          style: TextStyle(
                              color: Colors.orange.shade800,
                              fontSize: 12)),
                    ),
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
                          borderRadius:
                              BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      // Pop back to MyRequestsScreen
                      Navigator.of(context)
                        ..pop()  // payment screen
                        ..pop(); // my requests screen refresh
                    },
                    child: const Text('Done',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  // ══════════════════════════════════════════════════════════════
  // FAILED
  // ══════════════════════════════════════════════════════════════
  Widget _buildFailed() => FadeTransition(
        opacity: _resultFade,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _resultScale,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: const BoxDecoration(
                        color: Colors.red, shape: BoxShape.circle),
                    child: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 60),
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Payment Failed',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Something went wrong. Please try again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14)),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D9E8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      _resultCtrl.reset();
                      setState(() => _state = _PayState.form);
                    },
                    child: const Text('Try Again',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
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

  // ── Shared helpers ───────────────────────────────────────────
  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 13)),
      );

  InputDecoration _dec(
          {required String hint, required IconData icon}) =>
      InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        prefixIcon:
            Icon(icon, color: const Color(0xFF2D9E8A), size: 20),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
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

  Widget _secBadge(IconData icon, String label) =>
      Row(children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11, color: Colors.grey.shade500)),
      ]);

  Widget _txnRow(String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: Colors.grey, fontSize: 13)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ],
      );

  String _fmt(double p) {
    if (p >= 100000) return '${(p / 100000).toStringAsFixed(1)}L';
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

// ── Processing steps ─────────────────────────────────────────────
class _ProcessingSteps extends StatefulWidget {
  @override
  State<_ProcessingSteps> createState() => _ProcessingStepsState();
}

class _ProcessingStepsState extends State<_ProcessingSteps> {
  int _step = 0;
  Timer? _timer;

  final _steps = [
    'Verifying payment details…',
    'Connecting to bank…',
    'Authorizing payment…',
    'Completing transaction…',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 700), (t) {
      if (!mounted) return;
      setState(() {
        if (_step < _steps.length - 1) _step++;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 260,
        child: Column(
          children: List.generate(_steps.length, (i) {
            final done   = i < _step;
            final active = i == _step;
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
                                  color: Color(0xFF2D9E8A)))
                          : Icon(Icons.circle_outlined,
                              color: Colors.grey.shade300,
                              size: 20),
                ),
                const SizedBox(width: 12),
                Text(_steps[i],
                    style: TextStyle(
                      color: done
                          ? const Color(0xFF2D9E8A)
                          : active
                              ? Colors.black87
                              : Colors.grey.shade400,
                      fontSize: 13,
                      fontWeight: active
                          ? FontWeight.w600
                          : FontWeight.normal,
                    )),
              ]),
            );
          }),
        ),
      );
}

enum _PayState { form, processing, success, failed }

class _CardFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll(' ', '');
    final buf = StringBuffer();
    for (int i = 0; i < digits.length && i < 16; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(digits[i]);
    }
    final s = buf.toString();
    return TextEditingValue(
        text: s,
        selection: TextSelection.collapsed(offset: s.length));
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll('/', '');
    final buf = StringBuffer();
    for (int i = 0; i < digits.length && i < 4; i++) {
      if (i == 2) buf.write('/');
      buf.write(digits[i]);
    }
    final s = buf.toString();
    return TextEditingValue(
        text: s,
        selection: TextSelection.collapsed(offset: s.length));
  }
}