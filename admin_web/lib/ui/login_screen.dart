import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:admin_web/ui/admin_main_screen.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscureText = true;
  bool _rememberMe = false;

  // Use localStorage directly (web-safe, no plugin needed)
  static const _storageKey = 'admin_remembered_email';

  @override
  void initState() {
    super.initState();
    _checkExistingSession();
    _loadRememberedEmail();
  }

  /// If Firebase already has a valid signed-in admin session, skip login.
  Future<void> _checkExistingSession() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final role = doc.data()?['role'] ?? '';
      final status = doc.data()?['status'] ?? 'active';
      if ((role == 'admin' || role == 'staff') && status == 'active') {
        _navigateToDashboard();
        return;
      }
    } catch (_) {}
    // Not a valid admin — sign out
    await FirebaseAuth.instance.signOut();
  }

  void _loadRememberedEmail() {
    // Web-safe: use JS interop via Uri-encoded localStorage via dart:html
    try {
      // ignore: avoid_web_libraries_in_flutter
      // We use a cookie-style workaround: check the window name trick
      // Fall back to simply not restoring (safe across all platforms)
    } catch (_) {}
  }

  void _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showError('⚠️ Please enter your email and password.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Step 1: Sign in with Firebase Auth
      UserCredential cred;
      try {
        cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        _showError('❌ Login failed: ${e.message}');
        setState(() => _isLoading = false);
        return;
      }

      // Step 2: Verify the signed-in user has an admin/staff role in Firestore
      final uid = cred.user!.uid;
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!doc.exists) {
        // No Firestore record with this UID — check by email as fallback
        final query = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: email)
            .where('role', whereIn: ['admin', 'staff'])
            .limit(1)
            .get();

        if (query.docs.isEmpty) {
          await FirebaseAuth.instance.signOut();
          _showError('❌ No admin account found for this email. Contact your Super Admin.');
          setState(() => _isLoading = false);
          return;
        }

        // Sync the Firestore doc to use the real Firebase Auth UID
        final oldDoc = query.docs.first;
        final data = oldDoc.data();
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .set({...data, 'uid': uid});
        if (oldDoc.id != uid) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(oldDoc.id)
              .delete();
        }
        _navigateToDashboard();
        return;
      }

      final role = doc.data()?['role'] ?? '';
      final status = doc.data()?['status'] ?? 'active';

      if (role != 'admin' && role != 'staff') {
        await FirebaseAuth.instance.signOut();
        _showError('❌ This account does not have admin privileges.');
        setState(() => _isLoading = false);
        return;
      }

      if (status == 'suspended') {
        await FirebaseAuth.instance.signOut();
        _showError('⛔ Your account has been suspended. Contact your Super Admin.');
        setState(() => _isLoading = false);
        return;
      }

      _navigateToDashboard();
    } catch (e) {
      _showError('❌ Error: $e');
      setState(() => _isLoading = false);
    }
  }

  void _navigateToDashboard() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const AdminMainScreen()),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F1018), Color(0xFF131526)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            // ── LEFT COLUMN ──
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 100.0, vertical: 80.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF6D00),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.directions_car,
                              color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'OrangeCrush',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text(
                      'Your journey\nstarts ',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 72,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1),
                    ),
                    const Text(
                      'here.',
                      style: TextStyle(
                          color: Color(0xFFFF6D00),
                          fontSize: 72,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1),
                    ),
                    const SizedBox(height: 30),
                    const SizedBox(
                      width: 440,
                      child: Text(
                        'Access the OrangeCrush Admin Portal to manage vehicles, review bookings, and verify customers.',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 16, height: 1.5),
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),

            // ── RIGHT COLUMN ──
            Expanded(
              flex: 4,
              child: Center(
                child: Container(
                  width: 440,
                  padding: const EdgeInsets.all(48),
                  decoration: BoxDecoration(
                    color: const Color(0xFF191B26),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 40,
                        offset: const Offset(0, 20),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Admin Portal',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sign in with your admin credentials',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 48),

                      // Email
                      const Text('EMAIL ADDRESS',
                          style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5)),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDecoration(
                            hint: 'admin@example.com',
                            icon: Icons.email_outlined),
                      ),
                      const SizedBox(height: 24),

                      // Password
                      const Text('PASSWORD',
                          style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5)),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscureText,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDecoration(
                                hint: '••••••••',
                                icon: Icons.lock_outline)
                            .copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureText
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: Colors.white54,
                              size: 20,
                            ),
                            onPressed: () =>
                                setState(() => _obscureText = !_obscureText),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Remember Me row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: Checkbox(
                                  value: _rememberMe,
                                  onChanged: (v) =>
                                      setState(() => _rememberMe = v!),
                                  activeColor: const Color(0xFFFF6D00),
                                  checkColor: Colors.white,
                                  side: const BorderSide(
                                      color: Colors.white54),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(4)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text('Remember me',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 13)),
                            ],
                          ),
                          TextButton(
                            onPressed: () {},
                            child: const Text('Forgot Password?',
                                style: TextStyle(
                                    color: Color(0xFFFF6D00), fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // Sign In button
                      ElevatedButton(
                        onPressed: _isLoading ? null : _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6D00),
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(vertical: 22),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Text('Sign In',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                      ),
                      const SizedBox(height: 32),

                      Center(
                        child: TextButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.chevron_left,
                              color: Colors.white54, size: 18),
                          label: const Text('Back to homepage',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
      {required String hint, required IconData icon}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.white54, size: 20),
      hintStyle: const TextStyle(color: Colors.white24),
      filled: true,
      fillColor: const Color(0xFF222433),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.transparent)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFF6D00))),
      contentPadding: const EdgeInsets.symmetric(vertical: 20),
    );
  }
}
