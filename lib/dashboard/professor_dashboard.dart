import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/session_service.dart';
import '../models/session_model.dart';
import '../auth/auth_screen.dart';
import 'code_generation_screen.dart';
import 'session_detail_screen.dart';

class ProfessorDashboard extends StatefulWidget {
  const ProfessorDashboard({super.key});
  @override
  State<ProfessorDashboard> createState() => _ProfessorDashboardState();
}

class _ProfessorDashboardState extends State<ProfessorDashboard> {
  int _currentTab = 0;
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  bool _isSigningOut = false;
  String _profName = '';
  String _profUid = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _profUid = uid;
    final data = await _firestoreService.getData(collection: 'professors', docId: uid);
    if (data != null && mounted) {
      setState(() => _profName = data['name'] ?? 'Professor');
    }
  }

  Future<void> _handleSignOut() async {
    setState(() => _isSigningOut = true);
    await _authService.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => const AuthScreen()), (route) => false,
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
              _buildHeader(),
              Expanded(child: _buildTabContent()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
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
                _profName.isNotEmpty ? _profName[0].toUpperCase() : 'P',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome,', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
                Text(_profName, style: const TextStyle(color: AppTheme.textDark, fontSize: 18, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.notifications_none, color: AppTheme.textSecondary, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xE8FFFDF0),
            border: Border(top: BorderSide(color: AppTheme.glassBorder)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  _navItem(Icons.wifi_tethering, 'Live', 0),
                  _navItem(Icons.history_rounded, 'History', 1),
                  _navItem(Icons.people_rounded, 'Students', 2),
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
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.chocolate.withValues(alpha: 0.1) : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: selected ? AppTheme.chocolate : AppTheme.textDark.withValues(alpha: 0.5), size: 26),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(
                color: selected ? AppTheme.chocolate : AppTheme.textDark.withValues(alpha: 0.5),
                fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_currentTab) {
      case 0: return _LiveTab(profUid: _profUid);
      case 1: return _HistoryTab(profUid: _profUid);
      case 2: return _StudentsTab();
      case 3: return _ProfileTab(
          uid: _profUid,
          onSignOut: _handleSignOut,
          isSigningOut: _isSigningOut,
        );
      default: return const SizedBox();
    }
  }
}

// ============================================================
// LIVE TAB
// ============================================================
class _LiveTab extends StatefulWidget {
  final String profUid;
  const _LiveTab({required this.profUid});
  @override
  _LiveTabState createState() => _LiveTabState();
}

class _LiveTabState extends State<_LiveTab> {
  final SessionService _sessionService = SessionService();

  Future<void> _deactivate(String code) async {
    await _sessionService.deactivateSession(code);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: 28,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GradientButton(
              text: 'Start New Session',
              icon: Icons.add_circle_outline,
              onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const CodeGenerationScreen()),
              ),
              borderRadius: 4,
              height: 64,
            ),
            const SizedBox(height: 28),
            const Text('Active Session', style: TextStyle(color: AppTheme.textDark, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            _buildSessionsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionsList() {
    if (widget.profUid.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.olive)),
            const SizedBox(height: 8),
            Text('Loading profile...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
          ],
        ),
      );
    }
    return StreamBuilder<List<SessionModel>>(
      stream: _sessionService.streamActiveSessions(widget.profUid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Could not load sessions', style: TextStyle(color: AppTheme.textSecondary)));
        }
        final sessions = snapshot.data ?? [];
        if (sessions.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 24),
                IconChip.navy(icon: Icons.schedule, size: 56, iconSize: 28),
                const SizedBox(height: 12),
                Text('No active sessions', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                const SizedBox(height: 40),
                Icon(Icons.construction_rounded, color: AppTheme.textMuted, size: 24),
                const SizedBox(height: 8),
                Text('New features coming soon', style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
                const SizedBox(height: 16),
              ],
            ),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sessions.length,
          itemBuilder: (context, index) => _buildSessionCard(sessions[index]),
        );
      },
    );
  }

  Widget _buildSessionCard(SessionModel session) {
    final remaining = session.expiresAt.difference(DateTime.now());
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.itemBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.golden.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.navyBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(session.code, style: const TextStyle(color: AppTheme.chocolate, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 6)),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: remaining.inMinutes < 5 ? AppTheme.warningBg : AppTheme.successBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  remaining.inMinutes > 0 ? '${remaining.inMinutes}m ${remaining.inSeconds % 60}s' : 'Expiring',
                  style: TextStyle(
                    color: remaining.inMinutes < 5 ? AppTheme.golden : AppTheme.olive,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(session.subject, style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('${session.branch} \u2022 Year ${session.year} \u2022 Sem ${session.semester}', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 16)),
          const SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => SessionDetailScreen(session: session),
                )),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.chocolate,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text('View', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => _deactivate(session.code),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.dustyPink,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text('End', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HISTORY TAB
// ============================================================
class _HistoryTab extends StatefulWidget {
  final String profUid;
  const _HistoryTab({required this.profUid});
  @override
  _HistoryTabState createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  final SessionService _sessionService = SessionService();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: 28,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Session History', style: TextStyle(color: AppTheme.textDark, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    if (widget.profUid.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.olive)),
            const SizedBox(height: 8),
            Text('Loading profile...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
          ],
        ),
      );
    }
    return StreamBuilder<List<SessionModel>>(
      stream: _sessionService.streamExpiredSessions(widget.profUid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Could not load history', style: TextStyle(color: AppTheme.textSecondary)));
        }
        final sessions = snapshot.data ?? [];
        if (sessions.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconChip.navy(icon: Icons.history, size: 56, iconSize: 28),
                const SizedBox(height: 12),
                Text('No past sessions', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
              ],
            ),
          );
        }
        return ListView.builder(
          itemCount: sessions.length,
          itemBuilder: (context, index) => _buildItem(sessions[index]),
        );
      },
    );
  }

  Widget _buildItem(SessionModel session) {
    final dateStr = '${session.createdAt.day}/${session.createdAt.month}/${session.createdAt.year}';
    final timeStr = '${session.createdAt.hour.toString().padLeft(2, '0')}:${session.createdAt.minute.toString().padLeft(2, '0')}';
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => SessionDetailScreen(session: session),
      )),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2744),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Text(session.code, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${session.subject} \u2022 ${session.branch}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('$dateStr at $timeStr', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.white54, size: 20),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// STUDENTS TAB
// ============================================================
class _StudentsTab extends StatefulWidget {
  @override
  _StudentsTabState createState() => _StudentsTabState();
}

class _StudentsTabState extends State<_StudentsTab> {
  final FirestoreService _firestoreService = FirestoreService();
  List<Map<String, dynamic>> _students = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final students = await _firestoreService.queryDocuments(collection: 'students');
    if (mounted) setState(() { _students = students; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: 28,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('All Students', style: TextStyle(color: AppTheme.textDark, fontSize: 16, fontWeight: FontWeight.w700)),
                if (!_isLoading)
                  Text('${_students.length} total', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.chocolate))
                  : _students.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconChip.navy(icon: Icons.people_outline, size: 56, iconSize: 28),
                              const SizedBox(height: 12),
                              Text('No students registered yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            itemCount: _students.length,
                            itemBuilder: (context, index) {
                              final s = _students[index];
                              final name = '${s['firstName'] ?? ''} ${s['lastName'] ?? ''}';
                              final roll = s['rollNo'] ?? '';
                              final branch = s['branch'] ?? '';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppTheme.textDark.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppTheme.textDark.withValues(alpha: 0.12)),
                                ),
                                child: Row(
                                  children: [
                                      Container(
                                      width: 40, height: 40,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppTheme.chocolate,
                                      ),
                                      child: Center(
                                        child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(name, style: const TextStyle(color: AppTheme.textDark, fontSize: 14, fontWeight: FontWeight.w600)),
                                          Text('Roll: $roll \u2022 $branch', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PROFILE TAB
// ============================================================
class _ProfileTab extends StatefulWidget {
  final String uid;
  final VoidCallback onSignOut;
  final bool isSigningOut;

  const _ProfileTab({
    required this.uid,
    required this.onSignOut,
    required this.isSigningOut,
  });

  @override
  _ProfileTabState createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  final FirestoreService _firestoreService = FirestoreService();
  String _name = '';
  List<String> _branches = [];
  List<int> _years = [];
  List<int> _semesters = [];
  List<String> _subjects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.uid.isEmpty) return;
    final data = await _firestoreService.getData(collection: 'professors', docId: widget.uid);
    if (data != null && mounted) {
      setState(() {
        _name = data['name'] ?? '';
        _branches = List<String>.from(data['branches'] ?? []);
        _years = List<int>.from(data['years'] ?? []);
        _semesters = List<int>.from(data['semesters'] ?? []);
        _subjects = List<String>.from(data['subjects'] ?? []);
        _loading = false;
      });
    } else if (mounted) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && widget.uid.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.chocolate));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Profile',
            style: TextStyle(color: AppTheme.chocolate, fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.chocolate,
                  ),
                  child: Center(
                    child: Text(
                      _name.isNotEmpty ? _name[0].toUpperCase() : 'P',
                      style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _name.isNotEmpty ? _name : 'Professor',
                  style: const TextStyle(color: AppTheme.textDark, fontSize: 22, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          GlassCard(
            padding: const EdgeInsets.all(20),
            borderRadius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _infoItem(Icons.person_rounded, 'Name', _name.isNotEmpty ? _name : 'Not set'),
                if (_branches.isNotEmpty) ...[
                  const Divider(color: AppTheme.glassBorder, height: 24),
                  _infoItem(Icons.school_rounded, 'Branches', _branches.join(', ')),
                ],
                if (_years.isNotEmpty) ...[
                  const Divider(color: AppTheme.glassBorder, height: 24),
                  _infoItem(Icons.numbers_rounded, 'Years', _years.map((y) => y.toString()).join(', ')),
                ],
                if (_semesters.isNotEmpty) ...[
                  const Divider(color: AppTheme.glassBorder, height: 24),
                  _infoItem(Icons.layers_rounded, 'Semesters', _semesters.map((s) => s.toString()).join(', ')),
                ],
                if (_subjects.isNotEmpty) ...[
                  const Divider(color: AppTheme.glassBorder, height: 24),
                  _infoItem(Icons.menu_book_rounded, 'Subjects', _subjects.join(', ')),
                ],
                const Divider(color: AppTheme.glassBorder, height: 24),
                _infoItem(Icons.work_rounded, 'Role', 'Professor'),
              ],
            ),
          ),
          const SizedBox(height: 28),
          GradientButton(
            text: 'Sign Out',
            icon: Icons.logout,
            isOutline: true,
            isLoading: widget.isSigningOut,
            onTap: widget.onSignOut,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _infoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: AppTheme.navyBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppTheme.chocolate, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 14)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(color: AppTheme.textDark, fontSize: 15, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}
