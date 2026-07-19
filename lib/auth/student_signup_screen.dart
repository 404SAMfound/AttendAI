import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/student_signup_service.dart';
import '../models/student_model.dart';
import '../dashboard/student_dashboard.dart';
import 'student_login_screen.dart';
import 'face_registration_screen.dart';

class StudentSignupScreen extends StatefulWidget {
  const StudentSignupScreen({super.key});
  @override
  State<StudentSignupScreen> createState() => _StudentSignupScreenState();
}

class _StudentSignupScreenState extends State<StudentSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _rollNoCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  String? _selectedBranch;
  int? _selectedYear;
  int? _selectedSemester;
  String? _selectedGender;
  bool _isLoading = false;

  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final StudentSignupService _studentSignupService = StudentSignupService();

  final List<String> _branches = ['Computer Science & Engineering (CSE)', 'Information Technology (IT)', 'Electrical Engineering', 'ECE', 'Electronics & Tele-Communication Engineering', 'Mechanical Engineering', 'Civil Engineering', 'Bio-technology Engineering', 'Aerospace Engineering', 'Chemical Engineering', 'Electrical and Computer Engineering', 'AI/ML', 'Cyber Security', 'Internet of things', 'Data Science', 'Computer Science & Systems Engineering', 'Computer Science & Communication Engineering', 'Blockchain', 'Medical & Dental Sciences', 'MBA', 'BBA', 'BA LLB', 'BBA LLB', 'LLM', 'Nursing & Public Health', 'Media & Film', 'Liberal Studies & Humanities', 'Design & Fashion'];
  final List<int> _years = [1, 2, 3, 4];
  final List<int> _semesters = [1, 2, 3, 4, 5, 6, 7, 8];
  final List<String> _genders = ['Male', 'Female', 'Other'];

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _rollNoCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleNext() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordCtrl.text != _confirmPasswordCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Passwords do not match'),
          backgroundColor: AppTheme.chocolate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final email = _emailCtrl.text.trim();
      final password = _passwordCtrl.text;
      String uid;

      // 1) Try sign-in first — covers existing Auth + deleted Firestore case
      try {
        final existing = await _authService.signInWithEmail(email, password);
        uid = existing.user!.uid;
      } on FirebaseAuthException {
        // 2) Sign-in failed — create new Auth account
        final credential = await _authService.signUpWithEmail(email, password)
            .timeout(const Duration(seconds: 30));
        if (credential.user == null) throw Exception('Signup failed');
        uid = credential.user!.uid;
      }

      // 3) Check / recreate Firestore doc
      final doc = await _firestoreService.getData(collection: 'students', docId: uid);
      if (doc == null) {
        final student = StudentModel(
          uid: uid,
          firstName: _firstNameCtrl.text.trim(),
          lastName: _lastNameCtrl.text.trim(),
          rollNo: _rollNoCtrl.text.trim(),
          branch: _selectedBranch ?? '',
          year: _selectedYear ?? 1,
          semester: _selectedSemester ?? 1,
          email: email,
          gender: _selectedGender ?? '',
        );
        final error = await _studentSignupService.signupStudent(student)
            .timeout(const Duration(seconds: 30));
        if (error != null) throw Exception(error);
      }

      // 4) Proceed to face registration (or dashboard if already registered)
      if (!mounted) return;
      final hasFace = doc?['faceEmbedding'] != null;
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
        builder: (_) => hasFace ? const StudentDashboard() : FaceRegistrationScreen(studentUid: uid),
      ), (route) => false);
    } on FirebaseAuthException catch (e) {
      if (mounted && e.code != 'email-already-in-use') {
        // email-already-in-use means sign-up failed AND sign-in also failed (wrong password)
        // Silently redirect to login screen — no dialog
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => const StudentLoginScreen(),
        ));
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Auth error'),
            backgroundColor: AppTheme.chocolate,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Request timed out. Check your connection.'),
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
                  "Student Sign Up",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.chocolate),
                ),
                const SizedBox(height: 6),
                  Text(
                    'Fill in your details to get started',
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
                              'Fill in your details',
                              style: TextStyle(color: AppTheme.textDark, fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                              Text(
                                'Register to get started with face-based attendance',
                                style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15),
                            ),
                            const SizedBox(height: 20),
                            GlassTextField(label: 'First Name', controller: _firstNameCtrl, prefixIcon: Icons.person),
                            const SizedBox(height: 14),
                            GlassTextField(label: 'Last Name', controller: _lastNameCtrl, prefixIcon: Icons.person_outline),
                            const SizedBox(height: 14),
                            GlassTextField(label: 'Roll No', controller: _rollNoCtrl, prefixIcon: Icons.badge),
                            const SizedBox(height: 14),
                            GlassTextField(label: 'Email', controller: _emailCtrl, keyboardType: TextInputType.emailAddress, prefixIcon: Icons.email, validator: (v) => v != null && v.contains('@') ? null : 'Enter a valid email'),
                            const SizedBox(height: 14),
                            GlassTextField(label: 'Password', controller: _passwordCtrl, obscure: true, prefixIcon: Icons.lock, validator: (v) => v != null && v.length >= 6 ? null : 'Min 6 characters'),
                            const SizedBox(height: 14),
                            GlassTextField(label: 'Confirm Password', controller: _confirmPasswordCtrl, obscure: true, prefixIcon: Icons.lock_outline),
                            const SizedBox(height: 14),
                            GlassDropdown(label: 'Branch', value: _selectedBranch, items: _branches, onChanged: (v) => setState(() => _selectedBranch = v), icon: Icons.school),
                            const SizedBox(height: 14),
                            GlassDropdown(label: 'Year', value: _selectedYear, items: _years, onChanged: (v) => setState(() => _selectedYear = v), icon: Icons.numbers),
                            const SizedBox(height: 14),
                            GlassDropdown(label: 'Semester', value: _selectedSemester, items: _semesters, onChanged: (v) => setState(() => _selectedSemester = v), icon: Icons.layers),
                            const SizedBox(height: 14),
                            GlassDropdown(label: 'Gender', value: _selectedGender, items: _genders, onChanged: (v) => setState(() => _selectedGender = v), icon: Icons.wc),
                            const SizedBox(height: 28),
                            Align(
                              alignment: Alignment.centerRight,
                              child: GradientButton(
                                text: 'Next',
                                icon: Icons.arrow_forward,
                                width: 150,
                                isLoading: _isLoading,
                                onTap: _handleNext,
                              ),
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
