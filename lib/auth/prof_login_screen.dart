import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../dashboard/professor_dashboard.dart';
import 'prof_details_screen.dart';

class ProfLoginScreen extends StatefulWidget {
  const ProfLoginScreen({super.key});
  @override
  State<ProfLoginScreen> createState() => _ProfLoginScreenState();
}

class _ProfLoginScreenState extends State<ProfLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isLoading = false;

  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _isLoading = true);
    try {
      final credential = await _authService.signInWithGoogle();
      if (credential == null) return;
      await _checkAndRedirect(credential.user?.uid);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleEmailLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final credential = await _authService.signInWithEmail(
        _emailCtrl.text.trim(), _passwordCtrl.text.trim(),
      ).timeout(const Duration(seconds: 30));
      await _checkAndRedirect(credential.user?.uid);
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Request timed out. Check your connection and Firebase setup.'),
            backgroundColor: AppTheme.chocolate,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Login failed'),
            backgroundColor: AppTheme.chocolate,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppTheme.chocolate,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _checkAndRedirect(String? uid) async {
    if (uid == null) return;
    final existingData = await _firestoreService.getData(
      collection: 'professors', docId: uid,
    );
    if (!mounted) return;
    if (existingData != null) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
        builder: (_) => const ProfessorDashboard(),
      ), (route) => false);
    } else {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
        builder: (_) => const ProfDetailsScreen(),
      ), (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),
                const Text(
                  "Professor Login",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.chocolate),
                ),
                const SizedBox(height: 6),
                  Text(
                    'Sign in to manage your classes',
                    style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(28),
                    child: SingleChildScrollView(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Welcome back, Professor',
                              style: TextStyle(color: AppTheme.textDark, fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                              Text(
                                'Sign in to manage your classes',
                                style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15),
                            ),
                            const SizedBox(height: 24),
                            GradientButton(
                              text: 'Sign in with Google',
                              icon: Icons.g_mobiledata,
                              onTap: _isLoading ? null : _handleGoogleLogin,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Row(
                                children: [
                                  const Expanded(child: Divider(color: AppTheme.textMuted)),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('OR', style: TextStyle(color: AppTheme.textMuted, fontSize: 15)),
                                  ),
                                  const Expanded(child: Divider(color: AppTheme.textMuted)),
                                ],
                              ),
                            ),
                            GlassTextField(label: 'Email', controller: _emailCtrl, prefixIcon: Icons.email_outlined),
                            const SizedBox(height: 14),
                            GlassTextField(label: 'Password', controller: _passwordCtrl, obscure: true, prefixIcon: Icons.lock_outlined),
                            const SizedBox(height: 24),
                            GradientButton(
                              text: 'Login',
                              icon: Icons.arrow_forward,
                              isLoading: _isLoading,
                              onTap: _handleEmailLogin,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
