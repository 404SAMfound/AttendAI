import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/attendance_service.dart';
import '../services/firestore_service.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';

class SessionDetailScreen extends StatefulWidget {
  final SessionModel session;
  const SessionDetailScreen({super.key, required this.session});
  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  final AttendanceService _attendanceService = AttendanceService();
  final FirestoreService _firestoreService = FirestoreService();
  List<Map<String, dynamic>> _allStudents = [];
  bool _loadingStudents = true;
  final Map<String, Map<String, String>> _studentCache = {};

  @override
  void initState() {
    super.initState();
    _loadAllStudents();
  }

  Future<void> _loadAllStudents() async {
    final students = await _firestoreService.queryDocuments(
      collection: 'students',
      field: 'branch',
      isEqualTo: widget.session.branch,
    );
    final filtered = students.where((s) =>
      s['year'] == widget.session.year &&
      s['semester'] == widget.session.semester
    ).toList();
    if (mounted) setState(() { _allStudents = filtered; _loadingStudents = false; });
  }

  Future<void> _fillStudentCache(List<AttendanceModel> list) async {
    bool dirty = false;
    for (final a in list) {
      if (!_studentCache.containsKey(a.studentUid)) {
        dirty = true;
        final data = await _firestoreService.getData(collection: 'students', docId: a.studentUid);
        _studentCache[a.studentUid] = data != null
            ? {'name': '${data['firstName'] ?? ''} ${data['lastName'] ?? ''}'.trim(), 'roll': data['rollNo'] ?? ''}
            : {'name': 'Unknown', 'roll': ''};
      }
    }
    if (dirty && mounted) setState(() {});
  }

  String _studentName(Map<String, dynamic> s) {
    return '${s['firstName'] ?? ''} ${s['lastName'] ?? ''}'.trim();
  }

  String _studentRoll(Map<String, dynamic> s) {
    return s['rollNo'] ?? '';
  }

  String _getStatus(bool isPresent, bool isActive) {
    if (isPresent) return 'Present';
    if (isActive) return 'Pending';
    return 'Absent';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Present':
        return AppTheme.olive;
      case 'Pending':
        return AppTheme.golden;
      default:
        return AppTheme.dustyPink;
    }
  }

  Color _statusBg(String status) {
    switch (status) {
      case 'Present':
        return AppTheme.successBg;
      case 'Pending':
        return AppTheme.warningBg;
      default:
        return AppTheme.errorBg;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final isActive = session.active && session.expiresAt.isAfter(DateTime.now());
    final dateStr = '${session.createdAt.day}/${session.createdAt.month}/${session.createdAt.year}';
    final timeStr = '${session.createdAt.hour.toString().padLeft(2, '0')}:${session.createdAt.minute.toString().padLeft(2, '0')}';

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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Session ${session.code}', style: const TextStyle(color: AppTheme.chocolate, fontSize: 20, fontWeight: FontWeight.w900)),
                          Text('$dateStr at $timeStr', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.85), fontSize: 15)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: isActive ? AppTheme.successBg : AppTheme.itemBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(isActive ? 'Live' : 'Ended', style: TextStyle(
                        color: isActive ? AppTheme.olive : AppTheme.textSecondary,
                        fontSize: 12, fontWeight: FontWeight.w700,
                      )),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('${session.subject}  \u2022  ${session.branch}  \u2022  Year ${session.year}  \u2022  Sem ${session.semester}',
                  style: TextStyle(color: AppTheme.textDark, fontSize: 15)),
                const SizedBox(height: 20),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(20),
                    child: StreamBuilder<List<AttendanceModel>>(
                      stream: _attendanceService.streamSessionAttendance(session.code),
                      builder: (context, snapshot) {
                          final presentStudents = snapshot.data ?? [];
                          if (_allStudents.isEmpty && presentStudents.isNotEmpty) {
                            _fillStudentCache(presentStudents);
                          }
                          final presentUids = presentStudents.map((a) => a.studentUid).toSet();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Attendance', style: TextStyle(color: AppTheme.textDark, fontSize: 16, fontWeight: FontWeight.w700)),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.successBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text('${presentStudents.length} Present', style: TextStyle(color: AppTheme.olive, fontSize: 12, fontWeight: FontWeight.w700)),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: isActive ? AppTheme.warningBg : AppTheme.errorBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        isActive ? '${(_allStudents.length - presentStudents.length).clamp(0, _allStudents.length)} Pending' : '${(_allStudents.length - presentStudents.length).clamp(0, _allStudents.length)} Absent',
                                        style: TextStyle(
                                          color: isActive ? AppTheme.golden : AppTheme.dustyPink,
                                          fontSize: 12, fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                    Expanded(
                      child: _loadingStudents
                          ? const Center(child: CircularProgressIndicator(color: AppTheme.chocolate))
                          : _allStudents.isEmpty && presentStudents.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      IconChip.navy(icon: Icons.people_outline, size: 52, iconSize: 26),
                                      const SizedBox(height: 12),
                                      Text('No students in this class', style: TextStyle(color: AppTheme.textSecondary)),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                          itemCount: _allStudents.isNotEmpty ? _allStudents.length : presentStudents.length,
                                          itemBuilder: (context, index) {
                                            String uid, name, roll; bool isPresent;
                                            if (_allStudents.isNotEmpty) {
                                              final student = _allStudents[index];
                                              uid = student['id'] ?? '';
                                              isPresent = presentUids.contains(uid);
                                              name = _studentName(student);
                                              roll = _studentRoll(student);
                                            } else {
                                              final a = presentStudents[index];
                                              uid = a.studentUid;
                                              isPresent = true;
                                              final cached = _studentCache[uid] ?? {'name': 'Student', 'roll': ''};
                                              name = cached['name'] ?? 'Student';
                                              roll = cached['roll'] ?? uid.substring(0, 8);
                                            }
                                            final status = _getStatus(isPresent, isActive);
                                            return Container(
                                              margin: const EdgeInsets.only(bottom: 8),
                                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                              decoration: BoxDecoration(
                                                color: isPresent
                                                    ? AppTheme.successBg.withValues(alpha: 0.5)
                                                    : AppTheme.itemBg,
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: isPresent
                                                      ? AppTheme.olive.withValues(alpha: 0.2)
                                                      : AppTheme.glassBorder,
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                    Container(
                                                    width: 44, height: 44,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: isPresent ? AppTheme.olive : AppTheme.navyBg,
                                                    ),
                                                    child: Center(
                                                      child: Text('${index + 1}',
                                                        style: TextStyle(
                                                          color: isPresent ? Colors.white : AppTheme.chocolate,
                                                          fontSize: 15, fontWeight: FontWeight.w700,
                                                        )),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 14),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(name, style: TextStyle(color: AppTheme.textDark, fontSize: 16, fontWeight: FontWeight.w600)),
                                                        const SizedBox(height: 2),
                                                        Text('Roll: $roll', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
                                                      ],
                                                    ),
                                                  ),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                                      decoration: BoxDecoration(
                                                        color: _statusBg(status),
                                                        borderRadius: BorderRadius.circular(10),
                                                      ),
                                                      child: Text(status, style: TextStyle(
                                                        color: _statusColor(status),
                                                      fontSize: 11, fontWeight: FontWeight.w700,
                                                    )),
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
