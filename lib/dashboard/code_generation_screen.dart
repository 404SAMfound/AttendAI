import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/session_service.dart';
import '../services/firestore_service.dart';
import '../services/attendance_service.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';

class CodeGenerationScreen extends StatefulWidget {
  const CodeGenerationScreen({super.key});
  @override
  State<CodeGenerationScreen> createState() => _CodeGenerationScreenState();
}

class _CodeGenerationScreenState extends State<CodeGenerationScreen> {
  final SessionService _sessionService = SessionService();
  final FirestoreService _firestoreService = FirestoreService();
  final AttendanceService _attendanceService = AttendanceService();

  String? _selectedBranch;
  int? _selectedYear;
  int? _selectedSemester;
  String? _selectedSubject;

  List<String> _availableBranches = [];
  List<int> _availableYears = [];
  List<int> _availableSemesters = [];
  List<String> _availableSubjects = [];
  String _profName = '';

  SessionModel? _activeSession;
  Timer? _timer;
  int _remainingSeconds = 0;

  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _loadProfessorData();
  }

  Future<void> _loadProfessorData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final data = await _firestoreService.getData(collection: 'professors', docId: uid);
    if (data == null || !mounted) return;
    setState(() {
      _profName = data['name'] ?? '';
      _availableBranches = List<String>.from(data['branches'] ?? []);
      _availableYears = List<int>.from(data['years'] ?? []);
      _availableSemesters = List<int>.from(data['semesters'] ?? []);
      _availableSubjects = List<String>.from(data['subjects'] ?? []);
    });
  }

  Future<void> _generateCode() async {
    if (_selectedBranch == null || _selectedYear == null || _selectedSemester == null || _selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Select branch, year, semester, and subject'),
          backgroundColor: AppTheme.chocolate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      return;
    }
    setState(() => _isGenerating = true);
    try {
      final session = await _sessionService.createSession(
        professorName: _profName,
        branch: _selectedBranch!,
        year: _selectedYear!,
        semester: _selectedSemester!,
        subject: _selectedSubject!,
      );
      if (session != null && mounted) {
        setState(() { _activeSession = session; _remainingSeconds = 900; _isGenerating = false; });
        _startCountdown();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isGenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.chocolate,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      setState(() { _remainingSeconds--; if (_remainingSeconds <= 0) { timer.cancel(); _activeSession = null; } });
    });
  }

  Future<void> _deactivateSession() async {
    if (_activeSession == null) return;
    await _sessionService.deactivateSession(_activeSession!.code);
    _timer?.cancel();
    setState(() => _activeSession = null);
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.itemBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.arrow_back, color: AppTheme.textDark, size: 22),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('New Session', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.chocolate)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Create a new session code for students',
                  style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(28),
                    child: _activeSession != null ? _buildActiveSession() : _buildForm(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    if (_availableBranches.isEmpty) {
      return Center(
        child: Text('Loading your profile...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
      );
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Select Class Details', style: TextStyle(color: AppTheme.textDark, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Choose the parameters for the session code', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15)),
          const SizedBox(height: 20),
          GlassDropdown(label: 'Branch', value: _selectedBranch, items: _availableBranches, onChanged: (v) => setState(() => _selectedBranch = v), icon: Icons.school),
          const SizedBox(height: 14),
          GlassDropdown(label: 'Year', value: _selectedYear, items: _availableYears, onChanged: (v) => setState(() => _selectedYear = v), icon: Icons.numbers),
          const SizedBox(height: 14),
          GlassDropdown(label: 'Semester', value: _selectedSemester, items: _availableSemesters, onChanged: (v) => setState(() => _selectedSemester = v), icon: Icons.layers),
          const SizedBox(height: 14),
          GlassDropdown(label: 'Subject', value: _selectedSubject, items: _availableSubjects, onChanged: (v) => setState(() => _selectedSubject = v), icon: Icons.menu_book),
          const SizedBox(height: 30),
          GradientButton(
            text: 'Generate Code',
            icon: Icons.generating_tokens,
            isLoading: _isGenerating,
            onTap: _generateCode,
            borderRadius: 12,
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSession() {
    return Column(
      children: [
        const Text('Session Active', style: TextStyle(color: AppTheme.textDark, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          decoration: BoxDecoration(
            color: AppTheme.warningBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.golden.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Text('Share this code with students', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _activeSession!.code,
                  style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: AppTheme.chocolate, letterSpacing: 10),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Expires in ${_formatTime(_remainingSeconds)}',
                style: TextStyle(
                  color: _remainingSeconds < 120 ? AppTheme.golden : AppTheme.textDark.withValues(alpha: 0.7),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('${_activeSession!.subject}  \u2022  Year $_selectedYear  \u2022  Sem $_selectedSemester',
          style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: _buildStudentLiveList(),
        ),
        const SizedBox(height: 12),
        GradientButton(
          text: 'Deactivate Code',
          isOutline: true,
          onTap: _deactivateSession,
        ),
      ],
    );
  }

  Widget _buildStudentLiveList() {
    return StreamBuilder<List<AttendanceModel>>(
      stream: _attendanceService.streamSessionAttendance(_activeSession!.code),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error loading students', style: TextStyle(color: AppTheme.textSecondary)));
        }
        final students = snapshot.data ?? [];
        if (students.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconChip.navy(icon: Icons.hourglass_empty, size: 52, iconSize: 26),
                const SizedBox(height: 12),
                Text('Waiting for students...', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
                Text('Students will appear here as they check in', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 24, height: 24,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: AppTheme.successBg,
                  ),
                  child: const Icon(Icons.check, color: AppTheme.olive, size: 14),
                ),
                const SizedBox(width: 8),
                Text('${students.length} student${students.length > 1 ? 's' : ''} checked in',
                  style: TextStyle(color: AppTheme.olive, fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: students.length,
                itemBuilder: (context, index) {
                  final s = students[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.itemBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34, height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.chocolate,
                          ),
                          child: Center(
                            child: Text(s.studentUid.substring(0, 2).toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Student #${index + 1}', style: const TextStyle(color: AppTheme.textDark, fontSize: 14, fontWeight: FontWeight.w500)),
                              Text('${s.studentUid.substring(0, 8)}...', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 14)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.successBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('Present', style: TextStyle(color: AppTheme.olive, fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
