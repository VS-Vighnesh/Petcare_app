import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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

  // ── SIGN IN ───────────────────────────────────────────────────────────────
  Future<void> _signIn() async {
    if (_emailCtrl.text.isEmpty || _passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter email and password')));
      return;
    }

    // Capture context-dependent objects BEFORE any await
    final auth = context.read<AuthService>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => _loading = true);

    try {
      final user = await auth.signIn(_emailCtrl.text.trim(), _passCtrl.text);

      if (!mounted) return;
      setState(() => _loading = false);

      if (user == null) {
        messenger.showSnackBar(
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

      navigator.pushReplacement(MaterialPageRoute(builder: (_) => dest));
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  // ── FORGOT PASSWORD ───────────────────────────────────────────────────────
  //
  // Clean 2-step flow — no REST API, no oobCode hacks:
  //   Step 0: User enters email → we verify it exists in Firestore
  //   Step 1: We send Firebase reset email → show success confirmation
  //
  // This works regardless of Firebase "Email Enumeration Protection" setting,
  // never exposes API keys, and never causes widget lifecycle crashes.
  Future<void> _showForgotPasswordDialog() async {
    final emailCtrl = TextEditingController(text: _emailCtrl.text.trim());

    // Use a ValueNotifier-style approach with StatefulBuilder to avoid
    // any context leaks across async gaps
    int step = 0;
    bool loading = false;
    String verifiedEmail = '';

    InputDecoration fieldStyle(String hint, IconData icon) => InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: const Color(0xFF2D9E8A), size: 20),
          filled: true,
          fillColor: const Color(0xFFE8F0EE),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFF2D9E8A), width: 2)),
        );

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (ctx, setDS) {
          // ── Step 0: verify email exists in Firestore ──────────────
          Future<void> onVerifyEmail() async {
            final email = emailCtrl.text.trim();
            if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
              ScaffoldMessenger.of(dlgCtx).showSnackBar(
                  const SnackBar(content: Text('Enter a valid email address')));
              return;
            }

            setDS(() => loading = true);

            try {
              final snap = await FirebaseFirestore.instance
                  .collection('users')
                  .where('email', isEqualTo: email)
                  .limit(1)
                  .get();

              if (!ctx.mounted) return;

              if (snap.docs.isEmpty) {
                setDS(() => loading = false);
                ScaffoldMessenger.of(dlgCtx).showSnackBar(
                  const SnackBar(
                    content: Text('No account found with this email.'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              // Email exists — send the reset email
              await FirebaseAuth.instance
                  .sendPasswordResetEmail(email: email);

              if (!ctx.mounted) return;

              setDS(() {
                verifiedEmail = email;
                loading = false;
                step = 1; // Move to success screen
              });
            } catch (e) {
              if (!ctx.mounted) return;
              setDS(() => loading = false);
              ScaffoldMessenger.of(dlgCtx).showSnackBar(SnackBar(
                content: Text('Error: $e'),
                backgroundColor: Colors.red,
              ));
            }
          }

          // ── Dialog UI ─────────────────────────────────────────────
          return AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Row(children: [
              const Icon(Icons.lock_reset, color: Color(0xFF2D9E8A)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step == 0 ? 'Forgot Password' : 'Email Sent!',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ]),
            content: SingleChildScrollView(
              child: step == 0

                  // ── Step 0: Email entry ───────────────────────────
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Enter your registered email and we\'ll send you a password reset link.',
                          style:
                              TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        const Text('Email',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: fieldStyle(
                              'you@example.com', Icons.email_outlined),
                        ),
                      ],
                    )

                  // ── Step 1: Success screen ────────────────────────
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2D9E8A).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.mark_email_read_outlined,
                            color: Color(0xFF2D9E8A),
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Reset link sent to:',
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          verifiedEmail,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D9E8A),
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.blue.shade100),
                          ),
                          child: const Text(
                            '📧 Check your inbox (and spam folder). Click the link in the email to set a new password, then come back and sign in.',
                            style: TextStyle(fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
            ),
            actions: [
              if (step == 0) ...[
                TextButton(
                  onPressed:
                      loading ? null : () => Navigator.pop(dlgCtx),
                  child: const Text('Cancel',
                      style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D9E8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: loading ? null : onVerifyEmail,
                  child: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Send Reset Link',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D9E8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => Navigator.pop(dlgCtx),
                    child: const Text('Back to Sign In',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );

    emailCtrl.dispose();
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
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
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
                  style:
                      TextStyle(fontSize: 15, color: Color(0xFF555555))),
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
                decoration:
                    const InputDecoration(hintText: 'you@example.com'),
              ),
              const SizedBox(height: 14),

              // Password Field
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
                              color: Colors.white, strokeWidth: 2.5))
                      : const Text('Sign In',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),

              // Forgot Password
              TextButton(
                onPressed: _showForgotPasswordDialog,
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
            border:
                Border.all(color: selected ? color : Colors.grey.shade300),
          ),
          child: Column(children: [
            Icon(icon,
                color: selected ? Colors.white : Colors.grey, size: 22),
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