import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// NOTE: Firebase Storage is not used — image is shown locally only (mock).
// The photoUrl saved to Firestore is always '' (empty string).
// This avoids the "Image upload failed" error on Spark plan.

class SellCatScreen extends StatefulWidget {
  final String userId;
  final String userName;
  const SellCatScreen(
      {super.key, required this.userId, required this.userName});

  @override
  State<SellCatScreen> createState() => _SellCatScreenState();
}

class _SellCatScreenState extends State<SellCatScreen> {
  final _catNameCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  String? _breed;
  String? _gender;
  int _ageMonths = 1;
  bool _isVaccinated = false;
  bool _isNeutered = false;
  bool _loading = false;

  // Image is picked and shown locally — never uploaded to storage
  File? _imageFile;
  final _picker = ImagePicker();

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 85,
      );
      if (picked != null) setState(() => _imageFile = File(picked.path));
    } catch (e) {
      // Silently ignore — photo is optional
      debugPrint('Image pick error: $e');
    }
  }

  Future<void> _submit() async {
    if (_catNameCtrl.text.isEmpty ||
        _breed == null ||
        _gender == null ||
        _priceCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please fill all required fields')));
      return;
    }

    setState(() => _loading = true);
    try {
      // photoUrl is always '' — no Firebase Storage needed
      await FirebaseFirestore.instance.collection('cat_listings').add({
        'sellerId': widget.userId,
        'sellerName': widget.userName,
        'catName': _catNameCtrl.text.trim(),
        'breed': _breed,
        'age': _ageMonths,
        'gender': _gender,
        'color': _colorCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'price': double.tryParse(_priceCtrl.text) ?? 0,
        'photoUrl': '', // mock — no storage upload
        'isVaccinated': _isVaccinated,
        'isNeutered': _isNeutered,
        'createdAt': FieldValue.serverTimestamp(),
        'isAvailable': true,
      });

      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cat listed for sale successfully! 🎉'),
          backgroundColor: Color(0xFF2D9E8A),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  void dispose() {
    _catNameCtrl.dispose();
    _colorCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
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
                const Text('List Cat for Sale 🐈',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 20),

              // ── Photo Upload (mock — local preview only) ────────────
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 220,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _imageFile != null
                          ? const Color(0xFF2D9E8A)
                          : Colors.grey.shade300,
                      width: 2,
                    ),
                  ),
                  child: _imageFile != null
                      ? Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(_imageFile!,
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover),
                            ),
                            // "Preview only" label
                            Positioned(
                              bottom: 10,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    '📸 Preview only',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('🐈', style: TextStyle(fontSize: 48)),
                            const SizedBox(height: 12),
                            const Text(
                              'Tap to add cat photo (optional)',
                              style: TextStyle(
                                  color: Color(0xFF2D9E8A),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Photo preview only — not uploaded',
                              style: TextStyle(
                                  color: Colors.grey.shade500, fontSize: 12),
                            ),
                          ],
                        ),
                ),
              ),
              if (_imageFile != null) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.edit,
                        size: 16, color: Color(0xFF2D9E8A)),
                    label: const Text('Change Photo',
                        style: TextStyle(color: Color(0xFF2D9E8A))),
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Cat Name
              _label('Cat Name *'),
              _field(_catNameCtrl, 'e.g. Luna'),
              const SizedBox(height: 14),

              // Breed
              _label('Breed *'),
              DropdownButtonFormField<String>(
                value: _breed,
                decoration: _dropDeco(),
                hint: const Text('Select breed'),
                items: const [
                  DropdownMenuItem(value: 'Persian', child: Text('Persian')),
                  DropdownMenuItem(value: 'Siamese', child: Text('Siamese')),
                  DropdownMenuItem(
                      value: 'Maine Coon', child: Text('Maine Coon')),
                  DropdownMenuItem(value: 'Bengal', child: Text('Bengal')),
                  DropdownMenuItem(value: 'Ragdoll', child: Text('Ragdoll')),
                  DropdownMenuItem(
                      value: 'British Shorthair',
                      child: Text('British Shorthair')),
                  DropdownMenuItem(value: 'Sphynx', child: Text('Sphynx')),
                  DropdownMenuItem(
                      value: 'Scottish Fold', child: Text('Scottish Fold')),
                  DropdownMenuItem(
                      value: 'Abyssinian', child: Text('Abyssinian')),
                  DropdownMenuItem(
                      value: 'Russian Blue', child: Text('Russian Blue')),
                  DropdownMenuItem(
                      value: 'Mixed / Other', child: Text('Mixed / Other')),
                ],
                onChanged: (v) => setState(() => _breed = v),
              ),
              const SizedBox(height: 14),

              // Gender & Age Row
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Gender *'),
                      DropdownButtonFormField<String>(
                        value: _gender,
                        decoration: _dropDeco(),
                        hint: const Text('Select'),
                        items: const [
                          DropdownMenuItem(
                              value: 'Male', child: Text('Male')),
                          DropdownMenuItem(
                              value: 'Female', child: Text('Female')),
                        ],
                        onChanged: (v) => setState(() => _gender = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Age (months)'),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove, size: 18),
                              onPressed: () {
                                if (_ageMonths > 1) {
                                  setState(() => _ageMonths--);
                                }
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            Expanded(
                              child: Text(
                                '$_ageMonths',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add, size: 18),
                              onPressed: () =>
                                  setState(() => _ageMonths++),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 14),

              // Color
              _label('Color / Pattern'),
              _field(_colorCtrl, 'e.g. Tabby, White, Black & White'),
              const SizedBox(height: 14),

              // Price
              _label('Asking Price (₹) *'),
              TextField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'e.g. 5000',
                  filled: true,
                  fillColor: Colors.white,
                  prefixText: '₹ ',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Description
              _label('Description'),
              TextField(
                controller: _descCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText:
                      "Tell buyers about your cat's personality, habits, health history...",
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
                ),
              ),
              const SizedBox(height: 14),

              // Health Status
              _label('Health Status'),
              _checkRow(
                icon: Icons.vaccines,
                label: 'Vaccinated',
                value: _isVaccinated,
                onChanged: (v) =>
                    setState(() => _isVaccinated = v ?? false),
              ),
              const SizedBox(height: 6),
              _checkRow(
                icon: Icons.medical_services,
                label: 'Neutered / Spayed',
                value: _isNeutered,
                onChanged: (v) =>
                    setState(() => _isNeutered = v ?? false),
              ),
              const SizedBox(height: 24),

              // Submit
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
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : const Text('Post Listing',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t,
            style: const TextStyle(fontWeight: FontWeight.w500)),
      );

  Widget _field(TextEditingController ctrl, String hint) => TextField(
        controller: ctrl,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
      );

  InputDecoration _dropDeco() => InputDecoration(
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
      );

  Widget _checkRow({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) =>
      Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(children: [
          Icon(icon, color: const Color(0xFF2D9E8A), size: 20),
          const SizedBox(width: 12),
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
}