import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/firestore_service.dart';
import '../dashboard/professor_dashboard.dart';
import 'student_signup_screen.dart';
import 'student_login_screen.dart';
import 'prof_signup_screen.dart';
import 'prof_login_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isStudent = true;
  bool isLoginMode = false;
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkExistingAuth());
  }

  Future<void> _checkExistingAuth() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return;
    final existingData = await _firestoreService.getData(
      collection: 'professors',
      docId: user.uid,
    );
    if (existingData != null && mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => const ProfessorDashboard(),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 40),
                const Text(
                  "Attendance AI",
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.chocolate,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Smart Face Recognition System",
                  style: TextStyle(
                    color: AppTheme.textDark.withValues(alpha: 0.7),
                    fontSize: 15,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 30),
                _buildToggleRow(),
                const SizedBox(height: 24),
                Expanded(child: _buildGlassCard()),
                _buildBottomLink(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToggleRow() {
    return GlassCard(
      padding: const EdgeInsets.all(5),
      borderRadius: 22,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => isStudent = true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isStudent ? AppTheme.chocolate : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.school,
                      size: 18,
                      color: isStudent ? Colors.white : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Student",
                      style: TextStyle(
                        color: isStudent ? Colors.white : AppTheme.textSecondary,
                        fontWeight: isStudent ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => isStudent = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: !isStudent ? AppTheme.chocolate : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 18,
                      color: !isStudent ? Colors.white : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Professor",
                      style: TextStyle(
                        color: !isStudent ? Colors.white : AppTheme.textSecondary,
                        fontWeight: !isStudent ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassCard() {
    return Stack(
      children: [
        Positioned(
          top: -40,
          left: -40,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppTheme.dustyPink.withValues(alpha: 0.2),
                AppTheme.dustyPink.withValues(alpha: 0),
              ]),
            ),
          ),
        ),
        Positioned(
          bottom: -30,
          right: -50,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppTheme.golden.withValues(alpha: 0.15),
                AppTheme.golden.withValues(alpha: 0),
              ]),
            ),
          ),
        ),
        GlassCard(
          padding: const EdgeInsets.all(28),
          child: _buildCardContent(),
        ),
      ],
    );
  }

  Widget _buildCardContent() {
    if (isLoginMode) {
      return isStudent ? _buildStudentLoginCard() : _buildProfLoginCard();
    }
    return isStudent ? _buildStudentSignupCard() : _buildProfSignupCard();
  }

  Widget _buildStudentSignupCard() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconChip.navy(icon: Icons.person_add, size: 80, iconSize: 36),
          const SizedBox(height: 24),
          const Text(
            'New Student?',
            style: TextStyle(
              color: AppTheme.textDark,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Register your details and face\nto get started instantly.',
            style: TextStyle(
              color: AppTheme.textDark.withValues(alpha: 0.8),
              fontSize: 16,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          GradientButton(
            text: 'Sign Up',
            icon: Icons.arrow_forward,
            width: 200,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudentSignupScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentLoginCard() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconChip.navy(icon: Icons.face_retouching_natural, size: 80, iconSize: 36),
          const SizedBox(height: 24),
          const Text(
            'Welcome Back!',
            style: TextStyle(
              color: AppTheme.textDark,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Sign in using your registered\nface or email & password.',
            style: TextStyle(
              color: AppTheme.textDark.withValues(alpha: 0.8),
              fontSize: 16,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          GradientButton(
            text: 'Login',
            icon: Icons.login,
            width: 200,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudentLoginScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfSignupCard() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconChip.navy(icon: Icons.auto_awesome, size: 80, iconSize: 36),
          const SizedBox(height: 24),
          const Text(
            'New Professor?',
            style: TextStyle(
              color: AppTheme.textDark,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Create an account to manage\nclasses and attendance.',
            style: TextStyle(
              color: AppTheme.textDark.withValues(alpha: 0.8),
              fontSize: 16,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          GradientButton(
            text: 'Sign Up',
            icon: Icons.arrow_forward,
            width: 200,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfSignupScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfLoginCard() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconChip.navy(icon: Icons.login, size: 80, iconSize: 36),
          const SizedBox(height: 24),
          const Text(
            'Welcome Back!',
            style: TextStyle(
              color: AppTheme.textDark,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Sign in with your email or\nGoogle account.',
            style: TextStyle(
              color: AppTheme.textDark.withValues(alpha: 0.8),
              fontSize: 16,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          GradientButton(
            text: 'Login',
            icon: Icons.arrow_forward,
            width: 200,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfLoginScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomLink() {
    return GestureDetector(
      onTap: () => setState(() => isLoginMode = !isLoginMode),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              isLoginMode ? "New user? " : "Already registered? ",
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
            ),
            Text(
              isLoginMode ? "Sign Up" : "Login",
              style: const TextStyle(
                color: AppTheme.chocolate,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
