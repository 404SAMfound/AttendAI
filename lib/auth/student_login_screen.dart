import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:camera/camera.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/auth_service.dart';
import '../services/http_service.dart';
import '../services/firestore_service.dart';
import '../dashboard/student_dashboard.dart';
import 'face_registration_screen.dart';

class StudentLoginScreen extends StatefulWidget {
  const StudentLoginScreen({super.key});
  @override
  State<StudentLoginScreen> createState() => _StudentLoginScreenState();
}

class _StudentLoginScreenState extends State<StudentLoginScreen> {
  bool _useEmailLogin = false;

  // Face login
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isCapturing = false;
  File? _capturedImage;
  bool _isVerifying = false;
  String? _matchName;
  String? _errorMessage;
  final HttpService _httpService = HttpService();

  // Email login
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isEmailLoading = false;
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        final frontCamera = _cameras!.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => _cameras!.first,
        );
        _cameraController = CameraController(frontCamera, ResolutionPreset.medium);
        await _cameraController!.initialize();
        if (mounted) setState(() => _isCameraInitialized = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Camera error: ${e.toString()}');
      }
    }
  }

  Future<void> _captureAndVerify() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    setState(() { _isCapturing = true; _errorMessage = null; });
    try {
      final xFile = await _cameraController!.takePicture();
      final imageFile = File(xFile.path);
      setState(() { _capturedImage = imageFile; _isCapturing = false; _isVerifying = true; });

      final result = await _httpService.recognizeFace(imageFile: imageFile);
      final match = result['match'] as Map<String, dynamic>?;
      final token = result['token'] as String?;

      if (match != null && token != null && mounted) {
        await FirebaseAuth.instance.signInWithCustomToken(token);
        setState(() { _matchName = match['name'] ?? 'Student'; _isVerifying = false; });
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const StudentDashboard()),
            (route) => false,
          );
        }
      } else if (mounted) {
        setState(() { _errorMessage = 'Face not recognized. Please try again.'; _isVerifying = false; _capturedImage = null; });
      }
    } catch (e) {
      if (mounted) {
        setState(() { _errorMessage = 'Verification failed: ${e.toString()}'; _isVerifying = false; _capturedImage = null; });
      }
    }
  }

  Future<void> _handleEmailLogin() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter email and password'),
          backgroundColor: AppTheme.chocolate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      return;
    }
    setState(() => _isEmailLoading = true);
    try {
      final credential = await _authService.signInWithEmail(email, password);
      final uid = credential.user?.uid;
      if (uid != null && mounted) {
        final studentData = await _firestoreService.getData(collection: 'students', docId: uid);
        if (!mounted) return;
        final hasFace = studentData?['faceEmbedding'] != null;
        if (hasFace) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const StudentDashboard()),
            (route) => false,
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => FaceRegistrationScreen(studentUid: uid)),
            (route) => false,
          );
        }
      } else if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const StudentDashboard()),
          (route) => false,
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
      if (mounted) setState(() => _isEmailLoading = false);
    }
  }

  void _retry() {
    setState(() { _capturedImage = null; _matchName = null; _errorMessage = null; });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 10),
                const Text(
                  'Student Login',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.chocolate),
                ),
                const SizedBox(height: 6),
                Text(
                  _useEmailLogin ? 'Sign in with your email' : 'Sign in with your face',
                  style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(24),
                    child: _useEmailLogin ? _buildEmailLogin() : _buildFaceLogin(),
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => setState(() {
                    _useEmailLogin = !_useEmailLogin;
                    _errorMessage = null;
                    _matchName = null;
                    _capturedImage = null;
                  }),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _useEmailLogin ? 'Use Face Login instead? ' : 'Use Email Login instead? ',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                      ),
                      Text(
                        'Switch',
                        style: TextStyle(color: AppTheme.chocolate, fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFaceLogin() {
    return Column(
      children: [
        Expanded(child: _buildFaceBody()),
        const SizedBox(height: 16),
        _buildFaceButton(),
      ],
    );
  }

  Widget _buildFaceBody() {
    if (_errorMessage != null && _capturedImage == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconChip.warning(icon: Icons.error_outline, size: 64, iconSize: 32),
            const SizedBox(height: 16),
            Text(_errorMessage!, style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15), textAlign: TextAlign.center),
          ],
        ),
      );
    }

    if (_isVerifying) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 60, height: 60, child: CircularProgressIndicator(color: AppTheme.olive)),
            const SizedBox(height: 20),
            Text('Verifying face...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
          ],
        ),
      );
    }

    if (_matchName != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconChip.present(size: 72, iconSize: 36),
            const SizedBox(height: 20),
            Text('Welcome, $_matchName', style: const TextStyle(color: AppTheme.textDark, fontSize: 20, fontWeight: FontWeight.w700)),
          ],
        ),
      );
    }

    if (!_isCameraInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.olive),
            const SizedBox(height: 16),
            Text('Starting camera...', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.55), fontSize: 15)),
          ],
        ),
      );
    }

    if (_cameras == null || _cameras!.isEmpty) {
      return Center(
        child: Text('No camera available', style: TextStyle(color: AppTheme.textMuted, fontSize: 16)),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: CameraPreview(_cameraController!),
    );
  }

  Widget _buildFaceButton() {
    if (_errorMessage != null && _capturedImage == null) {
      return GradientButton(text: 'Retry', icon: Icons.refresh, onTap: _retry);
    }
    if (_matchName != null) return const SizedBox.shrink();
    if (_isCameraInitialized) {
      return GradientButton(
        text: _isCapturing ? 'Capturing...' : 'Capture & Login',
        icon: Icons.camera_alt,
        onTap: _isCapturing ? null : _captureAndVerify,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildEmailLogin() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconChip.navy(icon: Icons.email_outlined, size: 72, iconSize: 34),
                  const SizedBox(height: 20),
                  const Text(
                    'Login with Email',
                    style: TextStyle(color: AppTheme.textDark, fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 24),
                  GlassTextField(label: 'Email', controller: _emailCtrl, keyboardType: TextInputType.emailAddress, prefixIcon: Icons.email),
                  const SizedBox(height: 16),
                  GlassTextField(label: 'Password', controller: _passwordCtrl, obscure: true, prefixIcon: Icons.lock),
                  const SizedBox(height: 28),
                  GradientButton(
                    text: 'Login',
                    icon: Icons.login,
                    width: 200,
                    isLoading: _isEmailLoading,
                    onTap: _handleEmailLogin,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
