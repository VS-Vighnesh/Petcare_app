import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _role = 'pet_owner';
  String? _vetSpecialization;
  bool _obscure = true;
  bool _loading = false;

  Future<void> _register() async {
    if (_nameCtrl.text.isEmpty ||
        _emailCtrl.text.isEmpty ||
        _passCtrl.text.isEmpty ||
        _phoneCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')));
      return;
    }
    
    // Check if vet selected specialization
    if (_role == 'vet' && _vetSpecialization == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your specialization')));
      return;
    }
    
    if (_passCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Password must be at least 6 characters')));
      return;
    }
    
    setState(() => _loading = true);
    
    try {
      // FIXED: Pass specialization to register method
      final ok = await context.read<AuthService>().register(
            name: _nameCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            password: _passCtrl.text,
            phone: _phoneCtrl.text.trim(),
            role: _role,
            specialization: _vetSpecialization, // PASS specialization here
          );
      
      setState(() => _loading = false);
      if (!mounted) return;
      
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _role == 'vet'
                  ? 'Account created! Wait for admin approval to login. ✅'
                  : 'Account created! Please sign in. ✅',
            ),
          ),
        );
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Registration failed. Email may already be in use.')));
      }
    } catch (e) {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F0EE),
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(children: [
            const SizedBox(height: 8),

            // Logo Header
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D9E8A),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 28,
                  height: 28,
                  color: Colors.white,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.pets,
                        color: Colors.white, size: 28);
                  },
                ),
              ),
              const SizedBox(width: 12),
              const Text('Paw Friend',
                  style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 14),
            
            // Logo Image
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color.fromRGBO(0, 0, 0, 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 96,
                  height: 96,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(
                        Icons.pets,
                        size: 42,
                        color: Color(0xFF2D9E8A),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text('Join Paw Friend today! 🐾',
                style: TextStyle(
                    fontSize: 15, color: Color(0xFF555555))),
            const SizedBox(height: 18),

            // Role Tabs
            Row(children: [
              _roleTab('Pet Owner', Icons.person, 'pet_owner'),
              const SizedBox(width: 8),
              _roleTab(
                  'Veterinarian', Icons.medical_services, 'vet'),
              const SizedBox(width: 8),
              _roleTab('Admin', Icons.shield, 'admin'),
            ]),
            const SizedBox(height: 20),

            // Fields
            _label('Full Name'),
            TextField(
                controller: _nameCtrl,
                decoration:
                    const InputDecoration(hintText: 'John Doe')),
            const SizedBox(height: 12),

            _label('Email'),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration:
                  const InputDecoration(hintText: 'you@example.com'),
            ),
            const SizedBox(height: 12),

            _label('Password'),
            TextField(
              controller: _passCtrl,
              obscureText: _obscure,
              decoration: InputDecoration(
                hintText: '••••••••',
                suffixIcon: IconButton(
                  icon: Icon(_obscure
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () =>
                      setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: 12),

            _label('Phone Number'),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  hintText: '+91 9876543210'),
            ),
            const SizedBox(height: 12),

            // Vet Specialization (only shown for vet role)
            if (_role == 'vet') ...[
              _label('Specialization *'),
              DropdownButtonFormField<String>(
                value: _vetSpecialization,
                decoration: InputDecoration(
                  hintText: 'Select your specialization',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'General Practice',
                    child: Text('General Practice'),
                  ),
                  DropdownMenuItem(
                    value: 'Surgery',
                    child: Text('Surgery & Orthopedics'),
                  ),
                  DropdownMenuItem(
                    value: 'Dermatology',
                    child: Text('Dermatology'),
                  ),
                  DropdownMenuItem(
                    value: 'Emergency Care',
                    child: Text('Emergency Care'),
                  ),
                  DropdownMenuItem(
                    value: 'Dental Care',
                    child: Text('Dental Care'),
                  ),
                  DropdownMenuItem(
                    value: 'Cardiology',
                    child: Text('Cardiology'),
                  ),
                  DropdownMenuItem(
                    value: 'Neurology',
                    child: Text('Neurology'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _vetSpecialization = value;
                  });
                },
              ),
              const SizedBox(height: 8),
              // Info message for vets
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.orange.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange.shade700,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your account will be activated by admin after verification',
                        style: TextStyle(
                          color: Colors.orange.shade900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Create Account Button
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
                onPressed: _loading ? null : _register,
                child: _loading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5))
                    : const Text('Create Account',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 12),

            Row(mainAxisAlignment: MainAxisAlignment.center,
                children: [
              const Text('Already have an account? '),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Sign in',
                    style: TextStyle(
                        color: Color(0xFF2D9E8A),
                        fontWeight: FontWeight.bold)),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text,
              style:
                  const TextStyle(fontWeight: FontWeight.w500)),
        ),
      );

  Widget _roleTab(String label, IconData icon, String roleKey) {
    final selected = _role == roleKey;
    Color color;
    if (roleKey == 'vet') {
      color = const Color(0xFFF5A623);
    } else if (roleKey == 'admin') {
      color = const Color(0xFFE05252);
    } else {
      color = const Color(0xFF2D9E8A);
    }
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _role = roleKey;
          // Reset specialization when role changes
          if (roleKey != 'vet') {
            _vetSpecialization = null;
          }
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? color : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected ? color : Colors.grey.shade300),
          ),
          child: Column(children: [
            Icon(icon,
                color: selected ? Colors.white : Colors.grey,
                size: 20),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color:
                        selected ? Colors.white : Colors.grey)),
          ]),
        ),
      ),
    );
  }
}