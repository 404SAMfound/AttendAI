import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/auth_service.dart';
import '../services/prof_signup_service.dart';
import '../models/prof_model.dart';
import '../data/subjects_data.dart';
import '../dashboard/professor_dashboard.dart';

class ProfDetailsScreen extends StatefulWidget {
  const ProfDetailsScreen({super.key});
  @override
  State<ProfDetailsScreen> createState() => _ProfDetailsScreenState();
}

class _ProfDetailsScreenState extends State<ProfDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final List<String> _subjects = [];
  List<int> _years = [];
  List<int> _semesters = [];
  List<String> _branches = [];
  int? _selectedAge;

  final List<String> _allBranches = ['Computer Science & Engineering (CSE)', 'Information Technology (IT)', 'Electrical Engineering', 'ECE', 'Electronics & Tele-Communication Engineering', 'Mechanical Engineering', 'Civil Engineering', 'Bio-technology Engineering', 'Aerospace Engineering', 'Chemical Engineering', 'Electrical and Computer Engineering', 'AI/ML', 'Cyber Security', 'Internet of things', 'Data Science', 'Computer Science & Systems Engineering', 'Computer Science & Communication Engineering', 'Blockchain', 'Medical & Dental Sciences', 'MBA', 'BBA', 'BA LLB', 'BBA LLB', 'LLM', 'Nursing & Public Health', 'Media & Film', 'Liberal Studies & Humanities', 'Design & Fashion'];
  final List<int> _allYears = [1, 2, 3, 4];
  final List<int> _allSemesters = [1, 2, 3, 4, 5, 6, 7, 8];
  final List<int> _allAges = List.generate(83, (i) => i + 18);

  bool _isLoading = false;
  final AuthService _auth = AuthService();
  final ProfSignupService _profService = ProfSignupService();

  List<String> _filteredSubjects() {
    final all = getSubjectsForBranches(_branches);
    final q = _searchCtrl.text.trim().toLowerCase();
    var f = q.isEmpty ? all : all.where((s) => s.toLowerCase().contains(q)).toList();
    f.removeWhere((s) => _subjects.contains(s));
    return f;
  }

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _nameCtrl.text = user.displayName ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Select at-least one subject'),
          backgroundColor: AppTheme.chocolate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      return;
    }
    final uid = _auth.getCurrentUserId();
    if (uid == null) return;
    setState(() => _isLoading = true);
    try {
      final prof = ProfModel(
        uid: uid,
        name: _nameCtrl.text.trim(),
        age: _selectedAge ?? 0,
        phone: _phoneCtrl.text.trim(),
        years: _years,
        semesters: _semesters,
        branches: _branches,
        subjects: _subjects,
        email: FirebaseAuth.instance.currentUser?.email ?? '',
      );
      final err = await _profService.signupProfessor(prof);
      if (err != null) throw Exception(err);
      if (mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
          builder: (_) => const ProfessorDashboard(),
        ), (route) => false);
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
                  "Complete Your Profile",
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppTheme.chocolate),
                ),
                const SizedBox(height: 10),
                  Text(
                    'Fill in your professional details',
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
                            const Text('Fill in your professional details', style: TextStyle(color: AppTheme.textDark, fontSize: 16, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 20),
                            GlassTextField(label: 'Name', controller: _nameCtrl, prefixIcon: Icons.person),
                            const SizedBox(height: 14),
                            _buildAgeDropdown(),
                            const SizedBox(height: 14),
                            GlassTextField(label: 'Phone No', controller: _phoneCtrl, keyboardType: TextInputType.phone, prefixIcon: Icons.phone),
                            const SizedBox(height: 14),
                            _buildMultiSelectField('Years', _years, _allYears, (v) => setState(() => _years = v.cast<int>())),
                            const SizedBox(height: 14),
                            _buildMultiSelectField('Semesters', _semesters, _allSemesters, (v) => setState(() => _semesters = v.cast<int>())),
                            const SizedBox(height: 14),
                            _buildMultiSelectField('Branches', _branches, _allBranches, (v) {
                              final valid = getSubjectsForBranches(v.cast<String>()).toSet();
                              setState(() { _branches = v.cast<String>(); _subjects.removeWhere((s) => !valid.contains(s)); });
                            }),
                            const SizedBox(height: 14),
                            _buildSubjects(),
                            const SizedBox(height: 24),
                            GradientButton(
                              text: 'Save Details',
                              icon: Icons.check_rounded,
                              isLoading: _isLoading,
                              onTap: _save,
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

  Widget _buildAgeDropdown() {
    return GlassDropdown<int>(
      label: 'Age',
      value: _selectedAge,
      items: _allAges,
      onChanged: (v) => setState(() => _selectedAge = v),
      icon: Icons.cake,
    );
  }

  Widget _buildMultiSelectField(String label, List<dynamic> selected, List<dynamic> items, void Function(List<dynamic>) onChanged) {
    return GestureDetector(
      onTap: () async {
        final result = await _showDialog(label, items, selected);
        if (result != null) onChanged(result);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.itemBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            const SizedBox(height: 6),
            if (selected.isEmpty)
              Text('Select $label', style: TextStyle(color: AppTheme.textMuted, fontSize: 15))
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
    );
  }

  Future<List<dynamic>?> _showDialog(String title, List<dynamic> items, List<dynamic> selected) {
    return showDialog<List<dynamic>>(
      context: context,
      builder: (ctx) {
        final temp = List<dynamic>.from(selected);
        return StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: Text(title, style: const TextStyle(color: AppTheme.textDark)),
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
                    onChanged: (checked) { setD(() { checked == true ? temp.add(item) : temp.remove(item); }); },
                  );
                }).toList(),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, temp),
                child: Text('Done', style: TextStyle(color: AppTheme.chocolate, fontWeight: FontWeight.w700))),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubjects() {
    final filtered = _filteredSubjects();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
      children: [
        Text('Subjects', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        const SizedBox(height: 6),
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: AppTheme.textDark),
          decoration: InputDecoration(
            hintText: _branches.isEmpty ? 'Select branches first' : 'Search subjects...',
            hintStyle: TextStyle(color: AppTheme.textMuted),
            prefixIcon: Icon(Icons.search, color: AppTheme.textMuted, size: 20),
            filled: true, fillColor: AppTheme.itemBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppTheme.chocolate.withValues(alpha: 0.4))),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        if (_branches.isNotEmpty && filtered.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 140),
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(color: AppTheme.warmSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.glassBorder)),
            child: ListView(shrinkWrap: true, padding: EdgeInsets.zero,
              children: filtered.map((s) => ListTile(dense: true,
                title: Text(s, style: const TextStyle(color: AppTheme.textDark, fontSize: 13)),
                  trailing: Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: AppTheme.successBg),
                    child: Icon(Icons.add, color: AppTheme.olive, size: 18),
                  ),
                onTap: () { setState(() { _subjects.add(s); _searchCtrl.clear(); }); },
              )).toList(),
            ),
          ),
        if (_subjects.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 4,
            children: _subjects.map((s) => Container(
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
                  GestureDetector(onTap: () => setState(() => _subjects.remove(s)),
                    child: Icon(Icons.close, size: 14, color: AppTheme.textMuted)),
                ],
              ),
            )).toList(),
          ),
        ],
        if (_branches.isEmpty)
          Padding(padding: const EdgeInsets.only(top: 6),
            child: Text('Select branches first', style: TextStyle(color: AppTheme.textMuted, fontSize: 15))),
      ],
    );
  }
}
