import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/session_service.dart';
import '../models/session_model.dart';
import 'verification_pipeline_screen.dart';

class ActiveSessionsScreen extends StatefulWidget {
  const ActiveSessionsScreen({super.key});
  @override
  State<ActiveSessionsScreen> createState() => _ActiveSessionsScreenState();
}

class _ActiveSessionsScreenState extends State<ActiveSessionsScreen> {
  final SessionService _sessionService = SessionService();
  List<SessionModel> _sessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final sessions = await _sessionService.getAllActiveSessions();
    if (mounted) setState(() { _sessions = sessions; _isLoading = false; });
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
                    const Text(
                      'Active Sessions',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.chocolate),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _load,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.itemBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.refresh, color: AppTheme.textSecondary, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.olive))
                      : _sessions.isEmpty
                          ? _buildEmpty()
                          : ListView.builder(
                              itemCount: _sessions.length,
                              itemBuilder: (context, index) {
                                final s = _sessions[index];
                                final remaining = s.expiresAt.difference(DateTime.now());
                                return GestureDetector(
                                  onTap: () => Navigator.push(context, MaterialPageRoute(
                                    builder: (_) => VerificationPipelineScreen(session: s),
                                  )),
                                  child: GlassCard(
                                    margin: const EdgeInsets.only(bottom: 14),
                                    padding: const EdgeInsets.all(18),
                                    borderRadius: 22,
                                    borderColor: remaining.inMinutes < 5
                                        ? AppTheme.golden.withValues(alpha: 0.3)
                                        : AppTheme.olive.withValues(alpha: 0.2),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppTheme.chocolate,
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
                                              Text(s.professorName, style: const TextStyle(color: AppTheme.textDark, fontSize: 16, fontWeight: FontWeight.w700)),
                                              const SizedBox(height: 4),
                                              Text(s.subject, style: TextStyle(color: AppTheme.olive, fontSize: 13, fontWeight: FontWeight.w600)),
                                              const SizedBox(height: 2),
                                              Text('${s.branch} \u2022 Year ${s.year} \u2022 Sem ${s.semester}',
                                                style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: remaining.inMinutes < 5 ? AppTheme.warningBg : AppTheme.successBg,
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                              child: Text(
                                                remaining.inMinutes > 0 ? '${remaining.inMinutes}m' : 'Expiring',
                                                style: TextStyle(
                                                  color: remaining.inMinutes < 5 ? AppTheme.golden : AppTheme.olive,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Icon(Icons.arrow_forward_ios, size: 14, color: AppTheme.textMuted),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconChip.navy(icon: Icons.schedule, size: 64, iconSize: 32),
          const SizedBox(height: 20),
          Text('No active sessions', style: TextStyle(color: AppTheme.textSecondary, fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Wait for your professor to start a session', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
          const SizedBox(height: 32),
          GradientButton(
            text: 'Tap to Refresh',
            icon: Icons.refresh,
            width: 200,
            onTap: _load,
          ),
        ],
      ),
    );
  }
}
