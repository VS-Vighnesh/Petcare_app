import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../services/firestore_service.dart';
import '../../models/pet_model.dart';

class AddPetScreen extends StatefulWidget {
  final String userId;
  const AddPetScreen({super.key, required this.userId});
  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final _nameCtrl = TextEditingController();
  final _breedCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _wtCtrl = TextEditingController();
  bool _loading = false;
  File? _imageFile;
  final _fs = FirestoreService();
  final _picker = ImagePicker();

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        setState(() => _imageFile = File(pickedFile.path));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  Future<String?> _uploadImage() async {
    if (_imageFile == null) return null;
    try {
      final fileName =
          'pets/${widget.userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child(fileName);
      await ref.putFile(_imageFile!);
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint('Error uploading image: $e');
      return null;
    }
  }

  Future<void> _addPet() async {
    if (_nameCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cat name is required')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      String? photoUrl;
      if (_imageFile != null) {
        photoUrl = await _uploadImage();
      }
      await _fs.addPet(PetModel(
        id: '',
        name: _nameCtrl.text.trim(),
        breed: _breedCtrl.text.trim(),
        ownerId: widget.userId,
        age: int.tryParse(_ageCtrl.text) ?? 0,
        weight: double.tryParse(_wtCtrl.text) ?? 0,
        photoUrl: photoUrl,
      ));
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cat added successfully! 🎉'),
          backgroundColor: Color(0xFF2D9E8A),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _breedCtrl.dispose();
    _ageCtrl.dispose();
    _wtCtrl.dispose();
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
                const Text(
                  'Add Cat 🐈',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ]),
              const SizedBox(height: 20),

              // Cat Photo Upload
              Center(
                child: Column(children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                          color: const Color(0xFF2D9E8A),
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _imageFile != null
                          ? ClipOval(
                              child: Image.file(_imageFile!, fit: BoxFit.cover),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('🐈',
                                    style: TextStyle(fontSize: 36)),
                                SizedBox(height: 4),
                                Text(
                                  'Add Photo',
                                  style: TextStyle(
                                    color: Color(0xFF2D9E8A),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.camera_alt,
                        size: 18, color: Color(0xFF2D9E8A)),
                    label: Text(
                      _imageFile != null ? 'Change Photo' : 'Upload Cat Photo',
                      style: const TextStyle(
                          color: Color(0xFF2D9E8A),
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 24),

              // Cat Name
              _label('Cat Name *'),
              TextField(
                controller: _nameCtrl,
                decoration:
                    const InputDecoration(hintText: 'e.g. Whiskers'),
              ),
              const SizedBox(height: 14),

              // Breed
              _label('Breed'),
              DropdownButtonFormField<String>(
                value: _breedCtrl.text.isEmpty ? null : _breedCtrl.text,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Select breed',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                hint: const Text('Select cat breed'),
                items: const [
                  DropdownMenuItem(value: 'Persian', child: Text('Persian')),
                  DropdownMenuItem(value: 'Siamese', child: Text('Siamese')),
                  DropdownMenuItem(value: 'Maine Coon', child: Text('Maine Coon')),
                  DropdownMenuItem(value: 'Bengal', child: Text('Bengal')),
                  DropdownMenuItem(value: 'Ragdoll', child: Text('Ragdoll')),
                  DropdownMenuItem(value: 'British Shorthair', child: Text('British Shorthair')),
                  DropdownMenuItem(value: 'Sphynx', child: Text('Sphynx')),
                  DropdownMenuItem(value: 'Scottish Fold', child: Text('Scottish Fold')),
                  DropdownMenuItem(value: 'Abyssinian', child: Text('Abyssinian')),
                  DropdownMenuItem(value: 'Russian Blue', child: Text('Russian Blue')),
                  DropdownMenuItem(value: 'Mixed / Other', child: Text('Mixed / Other')),
                ],
                onChanged: (v) {
                  if (v != null) _breedCtrl.text = v;
                },
              ),
              const SizedBox(height: 14),

              // Age & Weight
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Age (years)'),
                      TextField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '2'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Weight (kg)'),
                      TextField(
                        controller: _wtCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '4.5'),
                      ),
                    ],
                  ),
                ),
              ]),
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
                  onPressed: _loading ? null : _addPet,
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text('Add Cat',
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

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(fontWeight: FontWeight.w500)),
      );
}