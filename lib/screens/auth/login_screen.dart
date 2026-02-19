import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../screens/admin/admin_panel.dart';
import '../../screens/vet/vet_dashboard.dart';
import '../../screens/pet_owner/owner_dashboard.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String _role = 'pet_owner';
  bool _obscure = true;
  bool _loading = false;

  Color get _roleColor {
    if (_role == 'vet') return const Color(0xFFF5A623);
    if (_role == 'admin') return const Color(0xFFE05252);
    return const Color(0xFF2D9E8A);
  }

  String get _roleSubtitle {
    if (_role == 'vet') return 'Treat patients';
    if (_role == 'admin') return 'Manage platform';
    return 'Manage your pets';
  }

  Future<void> _signIn() async {
    if (_emailCtrl.text.isEmpty || _passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter email and password')));
      return;
    }
    setState(() => _loading = true);
    
    try {
      final auth = context.read<AuthService>();
      final user = await auth.signIn(_emailCtrl.text.trim(), _passCtrl.text);
      
      setState(() => _loading = false);

      if (!mounted) return;
      
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid email or password')));
        return;
      }

      Widget dest;
      if (user.role == 'admin') {
        dest = const AdminPanel();
      } else if (user.role == 'vet') {
        dest = VetDashboard(vetId: user.uid, vetName: user.name);
      } else {
        dest = OwnerDashboard(userId: user.uid, userName: user.name);
      }

      // FIXED: Use pushReplacement instead of pushAndRemoveUntil
      // This prevents black screen when user presses back
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => dest));
    } catch (e) {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F0EE),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const SizedBox(height: 16),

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
                const Text(
                  'Paw Friend',
                  style: TextStyle(
                    fontSize: 28, fontWeight: FontWeight.bold),
                ),
              ]),
              const SizedBox(height: 20),

              // Logo Image
              Stack(alignment: Alignment.bottomRight, children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 110,
                      height: 110,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(
                            Icons.pets,
                            size: 48,
                            color: Color(0xFF2D9E8A),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: _roleColor,
                  child: const Icon(Icons.pets,
                      color: Colors.white, size: 16),
                ),
              ]),
              const SizedBox(height: 10),
              const Text('Welcome back! 👋',
                  style: TextStyle(
                      fontSize: 15, color: Color(0xFF555555))),
              const SizedBox(height: 20),

              // Role Tabs
              Row(children: [
                _roleTab('Pet Owner', Icons.person, 'pet_owner'),
                const SizedBox(width: 8),
                _roleTab('Veterinarian', Icons.medical_services, 'vet'),
                const SizedBox(width: 8),
                _roleTab('Admin', Icons.shield, 'admin'),
              ]),
              const SizedBox(height: 12),

              // Role Subtitle Badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 7),
                decoration: BoxDecoration(
                  color: _roleColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(_roleSubtitle,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13)),
              ),
              const SizedBox(height: 24),

              // Email Field
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Email',
                    style: TextStyle(fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    hintText: 'you@example.com'),
              ),
              const SizedBox(height: 14),

              // Password Field - FIXED: Proper password bullets
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Password',
                    style: TextStyle(fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 6),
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
              const SizedBox(height: 24),

              // Sign In Button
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
                  onPressed: _loading ? null : _signIn,
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5))
                      : const Text('Sign In',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),

              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Password reset coming soon!'),
                    ),
                  );
                },
                child: const Text('Forgot Password?',
                    style: TextStyle(
                        color: Color(0xFF2D9E8A),
                        fontWeight: FontWeight.w600)),
              ),

              Row(mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                const Text("Don't have an account? "),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RegisterScreen()),
                  ),
                  child: const Text('Sign up',
                      style: TextStyle(
                          color: Color(0xFF2D9E8A),
                          fontWeight: FontWeight.bold)),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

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
        onTap: () => setState(() => _role = roleKey),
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
                size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.grey)),
          ]),
        ),
      ),
    );
  }
}