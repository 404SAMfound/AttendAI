import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/prof_signup_service.dart';
import '../models/prof_model.dart';
import '../data/subjects_data.dart';
import '../dashboard/professor_dashboard.dart';

class ProfSignupScreen extends StatefulWidget {
  const ProfSignupScreen({super.key});
  @override
  State<ProfSignupScreen> createState() => _ProfSignupScreenState();
}

class _ProfSignupScreenState extends State<ProfSignupScreen> {
  bool _profAuthenticated = false;
  bool _isLoading = false;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  int? _selectedAge;
  List<int> _selectedYears = [];
  List<int> _selectedSemesters = [];
  List<String> _selectedBranches = [];
  final List<String> _selectedSubjects = [];

  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final ProfSignupService _profSignupService = ProfSignupService();

  final List<String> _branches = ['Computer Science & Engineering (CSE)', 'Information Technology (IT)', 'Electrical Engineering', 'ECE', 'Electronics & Tele-Communication Engineering', 'Mechanical Engineering', 'Civil Engineering', 'Bio-technology Engineering', 'Aerospace Engineering', 'Chemical Engineering', 'Electrical and Computer Engineering', 'AI/ML', 'Cyber Security', 'Internet of things', 'Data Science', 'Computer Science & Systems Engineering', 'Computer Science & Communication Engineering', 'Blockchain', 'Medical & Dental Sciences', 'MBA', 'BBA', 'BA LLB', 'BBA LLB', 'LLM', 'Nursing & Public Health', 'Media & Film', 'Liberal Studies & Humanities', 'Design & Fashion'];
  final List<int> _years = [1, 2, 3, 4];
  final List<int> _semesters = [1, 2, 3, 4, 5, 6, 7, 8];
  final List<int> _ages = List.generate(83, (i) => i + 18);

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignUp() async {
    setState(() => _isLoading = true);
    try {
      final credential = await _authService.signInWithGoogle();
      if (credential == null) return;
      final user = credential.user;
      if (user == null) return;

      final existing = await _firestoreService.getData(
        collection: 'professors', docId: user.uid,
      );
      if (existing != null && mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
          builder: (_) => const ProfessorDashboard(),
        ), (route) => false);
        return;
      }

      _nameCtrl.text = user.displayName ?? '';
      _emailCtrl.text = user.email ?? '';
      setState(() => _profAuthenticated = true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleEmailSignUp() async {
    if (_emailCtrl.text.trim().isEmpty || _passwordCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Fill email and password'),
          backgroundColor: AppTheme.chocolate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _authService.signUpWithEmail(
        _emailCtrl.text.trim(), _passwordCtrl.text.trim(),
      ).timeout(const Duration(seconds: 30));
      setState(() => _profAuthenticated = true);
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
      if (e.code == 'email-already-in-use' && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Account already exists! Please login instead.'),
            backgroundColor: AppTheme.chocolate,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
        Navigator.pop(context);
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Sign-up failed'),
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

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Select at least one subject'),
          backgroundColor: AppTheme.chocolate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      return;
    }
    final uid = _authService.getCurrentUserId();
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Complete authentication first'),
          backgroundColor: AppTheme.chocolate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final prof = ProfModel(
        uid: uid,
        name: _nameCtrl.text.trim(),
        age: _selectedAge ?? 0,
        phone: _phoneCtrl.text.trim(),
        years: _selectedYears,
        semesters: _selectedSemesters,
        branches: _selectedBranches,
        subjects: _selectedSubjects,
        email: _emailCtrl.text.trim(),
      );
      final error = await _profSignupService.signupProfessor(prof)
          .timeout(const Duration(seconds: 30));
      if (error != null) throw Exception(error);
      if (mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
          builder: (_) => const ProfessorDashboard(),
        ), (route) => false);
      }
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Request timed out.'),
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

  List<String> _filteredSubjects() {
    final all = getSubjectsForBranches(_selectedBranches);
    final q = _searchCtrl.text.trim().toLowerCase();
    var f = q.isEmpty ? all : all.where((s) => s.toLowerCase().contains(q)).toList();
    f.removeWhere((s) => _selectedSubjects.contains(s));
    return f;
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
                  "Professor Sign Up",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.chocolate),
                ),
                const SizedBox(height: 6),
                  Text(
                    'Create an account to manage classes',
                    style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(28),
                    child: SingleChildScrollView(
                      child: _profAuthenticated ? _buildDetailsForm() : _buildAuthStep(),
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

  Widget _buildAuthStep() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IconChip.navy(icon: Icons.lock, size: 56, iconSize: 28),
          const SizedBox(height: 16),
          const Text('Step 1: Create Account', style: TextStyle(color: AppTheme.textDark, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Choose your sign-up method', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15)),
          const SizedBox(height: 24),
          GradientButton(text: 'Sign up with Google', icon: Icons.g_mobiledata, onTap: _handleGoogleSignUp),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                const Expanded(child: Divider(color: AppTheme.textMuted)),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('OR', style: TextStyle(color: AppTheme.textMuted, fontSize: 15))),
                const Expanded(child: Divider(color: AppTheme.textMuted)),
              ],
            ),
          ),
          GlassTextField(label: 'Email', controller: _emailCtrl, prefixIcon: Icons.email_outlined),
          const SizedBox(height: 14),
          GlassTextField(label: 'Password', controller: _passwordCtrl, obscure: true, prefixIcon: Icons.lock_outlined),
          const SizedBox(height: 20),
          GradientButton(text: 'Sign Up with Email', icon: Icons.person_add, isLoading: _isLoading, onTap: _handleEmailSignUp),
        ],
      ),
    );
  }

  Widget _buildDetailsForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Step 2: Fill Details', style: TextStyle(color: AppTheme.textDark, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Complete your professor profile', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15)),
          const SizedBox(height: 20),
          GlassTextField(label: 'Name', controller: _nameCtrl, prefixIcon: Icons.person),
          const SizedBox(height: 14),
          _buildAgeDropdown(),
          const SizedBox(height: 14),
          GlassTextField(label: 'Phone No', controller: _phoneCtrl, keyboardType: TextInputType.phone, prefixIcon: Icons.phone),
          const SizedBox(height: 14),
          _buildMultiSelectField(label: 'Years', selected: _selectedYears, items: _years, icon: Icons.calendar_today, onChanged: (v) => setState(() => _selectedYears = v.cast<int>())),
          const SizedBox(height: 14),
          _buildMultiSelectField(label: 'Semesters', selected: _selectedSemesters, items: _semesters, icon: Icons.menu_book, onChanged: (v) => setState(() => _selectedSemesters = v.cast<int>())),
          const SizedBox(height: 14),
          _buildMultiSelectField(label: 'Branches', selected: _selectedBranches, items: _branches, icon: Icons.account_balance, onChanged: (v) {
            final valid = getSubjectsForBranches(v.cast<String>()).toSet();
            setState(() { _selectedBranches = v.cast<String>(); _selectedSubjects.removeWhere((s) => !valid.contains(s)); });
          }),
          const SizedBox(height: 14),
          _buildSubjectsField(),
          const SizedBox(height: 24),
          GradientButton(text: 'Complete Sign Up', icon: Icons.check_rounded, isLoading: _isLoading, onTap: _handleSubmit),
        ],
      ),
    );
  }

  Widget _buildAgeDropdown() {
    return GlassDropdown<int>(
      label: 'Age',
      value: _selectedAge,
      items: _ages,
      onChanged: (v) => setState(() => _selectedAge = v),
      icon: Icons.cake,
    );
  }

  Widget _buildMultiSelectField<T>({
    required String label, required List<T> selected, required List<T> items,
    required void Function(List<T>) onChanged, IconData? icon,
  }) {
    return GestureDetector(
      onTap: () async {
        final result = await _showMultiSelectDialog(label: label, items: items, selected: selected);
        if (result != null) onChanged(result);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xD0FFFDF0),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFC8C3B8)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, color: const Color(0xFF3A3A3A), size: 24),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 14)),
                  const SizedBox(height: 4),
                  if (selected.isEmpty)
                    Text('Select $label', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.6), fontSize: 15))
                  else
                    Wrap(spacing: 6, runSpacing: 4,
                      children: selected.map((item) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.navyBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(item.toString(), style: const TextStyle(fontSize: 12, color: AppTheme.textDark)),
                      )).toList(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<List<T>?> _showMultiSelectDialog<T>({
    required String label, required List<T> items, required List<T> selected,
  }) {
    return showDialog<List<T>>(
      context: context,
      builder: (ctx) {
        final temp = List<T>.from(selected);
        return StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: Text(label, style: const TextStyle(color: AppTheme.textDark)),
            backgroundColor: AppTheme.warmSurface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 400),
              child: ListView(shrinkWrap: true,
                children: items.map((item) {
                  final isSel = temp.contains(item);
                  return CheckboxListTile(
                    title: Text(item.toString(), style: const TextStyle(color: AppTheme.textDark, fontSize: 14)),
                    value: isSel,
                    activeColor: AppTheme.chocolate,
                    checkColor: Colors.white,
                    onChanged: (checked) {
                      setD(() { checked == true ? temp.add(item) : temp.remove(item); });
                    },
                  );
                }).toList(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, temp),
                child: Text('Done', style: TextStyle(color: AppTheme.chocolate, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubjectsField() {
    final filtered = _filteredSubjects();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
      children: [
        Text('Subjects', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        const SizedBox(height: 6),
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: AppTheme.textDark, fontSize: 20),
          cursorColor: AppTheme.chocolate,
          decoration: InputDecoration(
            hintText: _selectedBranches.isEmpty ? 'Select branches first' : 'Search subjects...',
            hintStyle: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.6)),
            prefixIcon: Icon(Icons.search, color: AppTheme.textMuted, size: 24),
            filled: true,
            fillColor: const Color(0xD0FFFDF0),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: const Color(0xFFC8C3B8))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppTheme.chocolate, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        if (_selectedBranches.isNotEmpty && filtered.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 140),
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: AppTheme.warmSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: ListView(shrinkWrap: true, padding: EdgeInsets.zero,
              children: filtered.map((s) => ListTile(dense: true,
                title: Text(s, style: const TextStyle(color: AppTheme.textDark, fontSize: 13)),
                  trailing: Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: AppTheme.successBg,
                    ),
                    child: Icon(Icons.add, color: AppTheme.olive, size: 18),
                  ),
                onTap: () { setState(() { _selectedSubjects.add(s); _searchCtrl.clear(); }); },
              )).toList(),
            ),
          ),
        if (_selectedSubjects.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 4,
            children: _selectedSubjects.map((s) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.navyBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s, style: const TextStyle(fontSize: 12, color: AppTheme.textDark)),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => setState(() => _selectedSubjects.remove(s)),
                    child: Icon(Icons.close, size: 14, color: AppTheme.textMuted),
                  ),
                ],
              ),
            )).toList(),
          ),
        ],
      ],
    );
  }
}
