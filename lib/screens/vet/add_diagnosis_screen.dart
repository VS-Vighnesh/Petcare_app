import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';

class AddDiagnosisScreen extends StatefulWidget {
  final String vetId;
  final String petId;
  final String petName;
  const AddDiagnosisScreen({
    super.key,
    required this.vetId,
    required this.petId,
    required this.petName,
  });
  @override
  State<AddDiagnosisScreen> createState() =>
      _AddDiagnosisScreenState();
}

class _AddDiagnosisScreenState extends State<AddDiagnosisScreen> {
  final _condCtrl = TextEditingController();
  final _detCtrl = TextEditingController();
  String? _severity;
  bool _loading = false;
  final _fs = FirestoreService();

  Future<void> _save() async {
    if (_condCtrl.text.isEmpty || _severity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Please fill condition and select severity')));
      return;
    }
    setState(() => _loading = true);
    await _fs.addDiagnosis({
      'petId': widget.petId,
      'vetId': widget.vetId,
      'condition': _condCtrl.text.trim(),
      'details': _detCtrl.text.trim(),
      'severity': _severity,
      'date': FieldValue.serverTimestamp(),
    });
    setState(() => _loading = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Diagnosis saved!')));
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _condCtrl.dispose();
    _detCtrl.dispose();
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
              // ── Header ──────────────────────────────────────────────
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const Text('Add Diagnosis',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 20),

              // ── Patient ─────────────────────────────────────────────
              const Text('Patient',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.petName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600)),
                    const Icon(Icons.pets,
                        color: Color(0xFF2D9E8A)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Condition ───────────────────────────────────────────
              const Text('Condition',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(
                controller: _condCtrl,
                decoration: const InputDecoration(
                    hintText: 'e.g. Skin allergy'),
              ),
              const SizedBox(height: 16),

              // ── Details ─────────────────────────────────────────────
              const Text('Details',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(
                controller: _detCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText:
                      'Describe symptoms, observations...',
                ),
              ),
              const SizedBox(height: 16),

              // ── Severity ────────────────────────────────────────────
              const Text('Severity',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _severity,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                hint: const Text('Select severity'),
                items: ['Mild', 'Moderate', 'Severe']
                    .map((s) =>
                        DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _severity = v),
              ),
              const SizedBox(height: 28),

              // ── Save Button ─────────────────────────────────────────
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
                  onPressed: _loading ? null : _save,
                  child: _loading
                      ? const CircularProgressIndicator(
                          color: Colors.white)
                      : const Text('Save Diagnosis',
                          style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
