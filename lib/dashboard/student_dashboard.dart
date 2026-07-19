import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/attendance_service.dart';
import '../services/session_service.dart';
import '../models/attendance_model.dart';
import '../models/session_model.dart';
import '../auth/auth_screen.dart';
import 'active_sessions_screen.dart';
import 'verification_pipeline_screen.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});
  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _currentTab = 0;
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final AttendanceService _attendanceService = AttendanceService();
  final SessionService _sessionService = SessionService();
  bool _isSigningOut = false;
  String _studentName = '';
  String _studentRoll = '';
  String _studentBranch = '';
  String _studentEmail = '';
  String _studentGender = '';
  int _studentSemester = 1;
  int _studentYear = 1;
  String _studentUid = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _studentUid = uid;
    final data = await _firestoreService.getData(collection: 'students', docId: uid);
    if (data == null && mounted) {
      // Student doc deleted — sign out & redirect
      await _authService.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
        builder: (_) => const AuthScreen(),
      ), (route) => false);
      return;
    }
    if (mounted) {
      setState(() {
        _studentName = '${data?['firstName'] ?? ''} ${data?['lastName'] ?? ''}';
        _studentRoll = data?['rollNo'] ?? '';
        _studentBranch = data?['branch'] ?? '';
        _studentEmail = data?['email'] ?? '';
        _studentGender = data?['gender'] ?? '';
        _studentSemester = data?['semester'] ?? 1;
        _studentYear = data?['year'] ?? 1;
      });
    }
  }

  Future<void> _handleSignOut() async {
    setState(() => _isSigningOut = true);
    await _authService.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              if (_currentTab == 0) _buildHomeHeader(),
              Expanded(child: _buildTabContent()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xE8FFFDF0),
            border: Border(
              top: BorderSide(color: AppTheme.glassBorder),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _navItem(Icons.home_rounded, 'Home', 0),
                  _navItem(Icons.wifi_tethering, 'Live', 1),
                  _navItem(Icons.history_rounded, 'History', 2),
                  _navItem(Icons.person_rounded, 'Profile', 3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = _currentTab == index;
    return GestureDetector(
      onTap: () => setState(() => _currentTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.chocolate.withValues(alpha: 0.1)
              : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected ? AppTheme.chocolate : AppTheme.textDark.withValues(alpha: 0.5),
              size: 26,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppTheme.chocolate : AppTheme.textDark.withValues(alpha: 0.5),
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_currentTab) {
      case 0: return _buildHome();
      case 1: return _ActiveSessionsTab(uid: _studentUid, sessionService: _sessionService);
      case 2: return _HistoryTab(studentUid: _studentUid, attendanceService: _attendanceService);
      case 3: return _ProfileTab(
          name: _studentName,
          roll: _studentRoll,
          branch: _studentBranch,
          email: _studentEmail,
          gender: _studentGender,
          semester: _studentSemester,
          year: _studentYear,
          onSignOut: _handleSignOut,
          isSigningOut: _isSigningOut,
        );
      default: return const SizedBox();
    }
  }

  Widget _buildHomeHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.chocolate,
              ),
              child: Center(
                child: Text(
                  _studentName.isNotEmpty ? _studentName[0].toUpperCase() : 'S',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                  Text(
                    'Welcome back,',
                    style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15),
                  ),
                Text(
                  _studentName.isNotEmpty ? _studentName : 'Student',
                  style: const TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.itemBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.notifications_none, color: AppTheme.textSecondary, size: 22),
          ),
        ],
      ),
    );
  }

  // ============ HOME TAB ============
  Widget _buildHome() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          _buildMarkAttendanceCard(),
          const SizedBox(height: 16),
          Expanded(child: _buildAttendanceHistory()),
        ],
      ),
    );
  }

  Widget _buildMarkAttendanceCard() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ActiveSessionsScreen()),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: AppTheme.chocolate,
          boxShadow: [
            BoxShadow(
              color: AppTheme.chocolate.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white.withValues(alpha: 0.15),
              ),
              child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 18),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mark Attendance',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Scan QR or enter session code',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceHistory() {
    if (_studentUid.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 24,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 28, height: 28,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.olive),
              ),
              const SizedBox(height: 8),
              Text('Loading...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
            ],
          ),
        ),
      );
    }
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Attendance',
                style: TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _currentTab = 2),
                child: Text(
                  'See all',
                  style: TextStyle(
                    color: AppTheme.chocolate,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder<List<AttendanceModel>>(
              stream: _attendanceService.streamStudentAttendance(_studentUid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconChip.warning(icon: Icons.cloud_off, size: 44, iconSize: 22),
                        const SizedBox(height: 8),
                        Text(
                          'Could not load records',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Check your connection',
                          style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }
                final records = snapshot.data ?? [];
                if (records.isEmpty && snapshot.connectionState == ConnectionState.active) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconChip.navy(icon: Icons.history, size: 44, iconSize: 22),
                        const SizedBox(height: 10),
                        Text(
                          'No records yet',
                          style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap "Mark Attendance" to start',
                          style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }
                if (records.isEmpty) {
                  return const SizedBox(
                    width: 28, height: 28,
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.olive)),
                  );
                }
                final displayRecords = records.take(5).toList();
                return ListView.builder(
                  itemCount: displayRecords.length,
                  itemBuilder: (context, index) {
                    final r = displayRecords[index];
                    final present = r.status == 'present';
                    final dateStr = '${r.timestamp.day}/${r.timestamp.month}';
                    final timeStr = '${r.timestamp.hour.toString().padLeft(2, '0')}:${r.timestamp.minute.toString().padLeft(2, '0')}';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.itemBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: present
                              ? AppTheme.olive.withValues(alpha: 0.2)
                              : AppTheme.dustyPink.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: present ? AppTheme.successBg : AppTheme.errorBg,
                              boxShadow: [
                                BoxShadow(
                                  color: present ? AppTheme.olive.withValues(alpha: 0.3) : AppTheme.dustyPink.withValues(alpha: 0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Icon(
                              present ? Icons.check_rounded : Icons.close_rounded,
                              color: present ? AppTheme.olive : AppTheme.dustyPink,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.subject,
                                  style: const TextStyle(
                                    color: AppTheme.textDark,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$dateStr at $timeStr',
                                  style: TextStyle(
                                    color: AppTheme.textDark.withValues(alpha: 0.55),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: present ? AppTheme.successBg : AppTheme.errorBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              present ? 'Present' : 'Absent',
                              style: TextStyle(
                                color: present ? AppTheme.olive : AppTheme.dustyPink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============ ACTIVE SESSIONS TAB (Live) ============
class _ActiveSessionsTab extends StatefulWidget {
  final String uid;
  final SessionService sessionService;
  const _ActiveSessionsTab({required this.uid, required this.sessionService});
  @override
  _ActiveSessionsTabState createState() => _ActiveSessionsTabState();
}

class _ActiveSessionsTabState extends State<_ActiveSessionsTab> {
  List<SessionModel> _sessions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final sessions = await widget.sessionService.getAllActiveSessions();
      if (mounted) setState(() { _sessions = sessions; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Live Sessions',
            style: TextStyle(
              color: AppTheme.chocolate,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Active sessions near you',
            style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.olive))
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconChip.warning(icon: Icons.cloud_off, size: 56, iconSize: 28),
                            const SizedBox(height: 12),
                            Text('Could not load sessions', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                            const SizedBox(height: 8),
                            GradientButton(text: 'Retry', icon: Icons.refresh, onTap: _load),
                          ],
                        ),
                      )
                    : _sessions.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconChip.navy(icon: Icons.hourglass_empty, size: 56, iconSize: 28),
                                const SizedBox(height: 16),
                                Text('No active sessions', style: TextStyle(color: AppTheme.textSecondary, fontSize: 18)),
                                const SizedBox(height: 8),
                                Text('Wait for your professor to start one', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
                                const SizedBox(height: 24),
                                GradientButton(text: 'Refresh', icon: Icons.refresh, onTap: _load),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              itemCount: _sessions.length,
                              itemBuilder: (context, index) {
                                final s = _sessions[index];
                                final remaining = s.expiresAt.difference(DateTime.now());
                                return GestureDetector(
                                  onTap: () => Navigator.push(context, MaterialPageRoute(
                                    builder: (_) => VerificationPipelineScreen(session: s),
                                  )),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(22),
                                      color: AppTheme.chocolate,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.chocolate.withValues(alpha: 0.2),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white.withValues(alpha: 0.15),
                                          ),
                                          child: Center(
                                            child: Text(
                                              s.professorName.isNotEmpty ? s.professorName[0].toUpperCase() : '?',
                                              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(s.professorName, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                                              const SizedBox(height: 4),
                                              Text(s.subject, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13, fontWeight: FontWeight.w600)),
                                              const SizedBox(height: 2),
                                              Text('${s.branch} \u2022 Year ${s.year} \u2022 Sem ${s.semester}',
                                                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 14)),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                              child: Text(
                                                remaining.inMinutes > 0 ? '${remaining.inMinutes}m' : 'Expiring',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white54),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

// ============ HISTORY TAB ============
class _HistoryTab extends StatefulWidget {
  final String studentUid;
  final AttendanceService attendanceService;
  const _HistoryTab({required this.studentUid, required this.attendanceService});
  @override
  _HistoryTabState createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  @override
  Widget build(BuildContext context) {
    if (widget.studentUid.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            const Text(
              'Attendance History',
              style: TextStyle(
                color: AppTheme.chocolate,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Complete record of your attendance',
              style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconChip.navy(icon: Icons.history, size: 56, iconSize: 28),
                    const SizedBox(height: 16),
                    Text('No history yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 18)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Attendance History',
            style: TextStyle(
              color: AppTheme.chocolate,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Complete record of your attendance',
            style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<List<AttendanceModel>>(
              stream: widget.attendanceService.streamStudentAttendance(widget.studentUid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconChip.warning(icon: Icons.cloud_off, size: 56, iconSize: 28),
                        const SizedBox(height: 12),
                        Text('Could not load history', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('Check your connection', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 14)),
                      ],
                    ),
                  );
                }
                final records = snapshot.data ?? [];
                if (records.isEmpty && !snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconChip.navy(icon: Icons.history, size: 56, iconSize: 28),
                        const SizedBox(height: 16),
                        Text(
                          'No history yet',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 18),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Mark your first attendance to see it here',
                          style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final r = records[index];
                    final present = r.status == 'present';
                    final dateStr = '${r.timestamp.day}/${r.timestamp.month}/${r.timestamp.year}';
                    final timeStr = '${r.timestamp.hour.toString().padLeft(2, '0')}:${r.timestamp.minute.toString().padLeft(2, '0')}';
                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      borderRadius: 18,
                      borderColor: present
                          ? AppTheme.olive.withValues(alpha: 0.2)
                          : AppTheme.dustyRose.withValues(alpha: 0.2),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: present ? AppTheme.successBg : AppTheme.errorBg,
                              boxShadow: [
                                BoxShadow(
                                  color: present ? AppTheme.olive.withValues(alpha: 0.3) : AppTheme.dustyPink.withValues(alpha: 0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Icon(
                              present ? Icons.check_rounded : Icons.close_rounded,
                              color: present ? AppTheme.olive : AppTheme.dustyPink,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.subject,
                                  style: const TextStyle(color: AppTheme.textDark, fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '$dateStr at $timeStr',
                                  style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                present ? 'Present' : 'Absent',
                                style: TextStyle(
                                  color: present ? AppTheme.olive : AppTheme.dustyPink,
                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                r.sessionCode,
                                style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============ PROFILE TAB ============
class _ProfileTab extends StatelessWidget {
  final String name;
  final String roll;
  final String branch;
  final String email;
  final String gender;
  final int semester;
  final int year;
  final VoidCallback onSignOut;
  final bool isSigningOut;

  const _ProfileTab({
    required this.name,
    required this.roll,
    required this.branch,
    required this.email,
    required this.gender,
    required this.semester,
    required this.year,
    required this.onSignOut,
    required this.isSigningOut,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Profile',
            style: TextStyle(
              color: AppTheme.chocolate,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.chocolate,
                  ),
                  child: Center(
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'S',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name.isNotEmpty ? name : 'Student',
                  style: const TextStyle(color: AppTheme.textDark, fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  roll.isNotEmpty ? 'Roll: $roll' : '',
                  style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          GlassCard(
            padding: const EdgeInsets.all(20),
            borderRadius: 20,
            child: Column(
              children: [
                _profileInfo(Icons.email_outlined, 'Email', email.isNotEmpty ? email : 'Not set'),
                const Divider(color: AppTheme.glassBorder, height: 24),
                _profileInfo(Icons.school_rounded, 'Branch', branch.isNotEmpty ? branch : 'Not set'),
                const Divider(color: AppTheme.glassBorder, height: 24),
                _profileInfo(Icons.badge_rounded, 'Roll No', roll.isNotEmpty ? roll : 'Not set'),
                const Divider(color: AppTheme.glassBorder, height: 24),
                _profileInfo(Icons.wc_rounded, 'Gender', gender.isNotEmpty ? gender : 'Not set'),
                const Divider(color: AppTheme.glassBorder, height: 24),
                _profileInfo(Icons.numbers_rounded, 'Year', year.toString()),
                const Divider(color: AppTheme.glassBorder, height: 24),
                _profileInfo(Icons.layers_rounded, 'Semester', semester.toString()),
                const Divider(color: AppTheme.glassBorder, height: 24),
                _profileInfo(Icons.person_rounded, 'Role', 'Student'),
              ],
            ),
          ),
          const SizedBox(height: 28),
          GradientButton(
            text: 'Sign Out',
            icon: Icons.logout,
            isOutline: true,
            isLoading: isSigningOut,
            onTap: onSignOut,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _profileInfo(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.navyBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppTheme.chocolate, size: 20),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 14),
            ),
            Text(
              value,
              style: const TextStyle(color: AppTheme.textDark, fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ],
    );
  }
}
