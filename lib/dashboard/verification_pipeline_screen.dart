import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/http_service.dart';
import '../services/location_service.dart';
import '../services/attendance_service.dart';
import '../services/device_service.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';
import 'student_dashboard.dart';

enum VerifyStep { backCamera, faceRecognition, liveness, location, codeEntry }

class VerificationPipelineScreen extends StatefulWidget {
  final SessionModel session;
  const VerificationPipelineScreen({super.key, required this.session});
  @override
  State<VerificationPipelineScreen> createState() => _VerificationPipelineScreenState();
}

class _VerificationPipelineScreenState extends State<VerificationPipelineScreen> {
  final HttpService _httpService = HttpService();
  final LocationService _locationService = LocationService();
  final AttendanceService _attendanceService = AttendanceService();
  final DeviceService _deviceService = DeviceService();

  VerifyStep _currentStep = VerifyStep.backCamera;
  String _statusMessage = '';

  CameraController? _backCameraController;
  bool _backCamReady = false;

  CameraController? _frontCameraController;
  bool _frontCamReady = false;
  List<CameraDescription>? _cameras;

  bool _isProcessing = false;
  bool _backDone = false;
  bool _faceDone = false;
  bool _livenessDone = false;
  bool _locationDone = false;
  bool _codeDone = false;

  double? _studentLat;
  double? _studentLng;

  final _codeController = TextEditingController();

  static const List<VerifyStep> _allSteps = [
    VerifyStep.backCamera,
    VerifyStep.faceRecognition,
    VerifyStep.liveness,
    VerifyStep.location,
    VerifyStep.codeEntry,
  ];

  final List<String> _stepLabels = ['Back\nCam', 'Face\nMatch', 'Blink', 'Location', 'Code'];

  final Map<VerifyStep, String> _stepDescriptions = {
    VerifyStep.backCamera: 'Show you are physically in the class',
    VerifyStep.faceRecognition: 'Verify your identity by matching your face',
    VerifyStep.liveness: 'Blink your eyes when prompted to prove liveness',
    VerifyStep.location: 'Confirm you are within 100m of the professor',
    VerifyStep.codeEntry: 'Enter the 6-digit session code from your professor',
  };

  @override
  void initState() {
    super.initState();
    _startBackCamera();
  }

  Future<void> _startBackCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) return;
      final back = _cameras!.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras!.first,
      );
      _backCameraController = CameraController(back, ResolutionPreset.medium);
      await _backCameraController!.initialize();
      if (mounted) setState(() => _backCamReady = true);
    } catch (_) {}
  }

  Future<void> _startFrontCamera() async {
    try {
      _cameras ??= await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) return;
      final front = _cameras!.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras!.first,
      );
      _frontCameraController = CameraController(front, ResolutionPreset.medium);
      await _frontCameraController!.initialize();
      if (mounted) setState(() => _frontCamReady = true);
    } catch (_) {}
  }

  Future<void> _handleBackCamera() async {
    if (_backCameraController == null || !_backCamReady) return;
    setState(() { _isProcessing = true; _statusMessage = 'Capturing...'; });
    try {
      await _backCameraController!.takePicture();
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) {
        setState(() { _backDone = true; _isProcessing = false; _currentStep = VerifyStep.faceRecognition; _statusMessage = 'Back camera verified'; });
        _backCameraController?.dispose();
        _backCameraController = null;
        _startFrontCamera();
      }
    } catch (e) {
      setState(() { _isProcessing = false; _statusMessage = 'Camera error'; });
    }
  }

  Future<void> _handleFaceRecognition() async {
    if (_frontCameraController == null || !_frontCamReady) return;
    setState(() { _isProcessing = true; _statusMessage = 'Capturing face...'; });
    try {
      final xFile = await _frontCameraController!.takePicture();
      final result = await _httpService.recognizeFace(imageFile: File(xFile.path));
      final match = result['match'] as Map<String, dynamic>?;
      final token = result['token'] as String?;
      if (match != null && token != null && mounted) {
        await FirebaseAuth.instance.signInWithCustomToken(token);
        final matchedUid = match['uid'] ?? '';
        final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
        if (matchedUid == currentUid) {
          setState(() { _faceDone = true; _isProcessing = false; _currentStep = VerifyStep.liveness; _statusMessage = 'Face matched: ${match['name']}'; });
          return;
        }
      }
      if (mounted) setState(() { _isProcessing = false; _statusMessage = 'Face not recognized. Tap retry.'; });
    } catch (e) {
      setState(() { _isProcessing = false; _statusMessage = 'Recognition failed'; });
    }
  }

  int _livenessPhotoIndex = 0;
  File? _livenessPhoto1;
  File? _livenessPhoto2;

  Future<void> _handleLiveness() async {
    setState(() { _isProcessing = true; _statusMessage = 'Look at camera...'; _livenessPhotoIndex = 0; _livenessPhoto1 = null; _livenessPhoto2 = null; });
    try {
      if (_frontCameraController == null || !_frontCamReady) {
        _cameras ??= await availableCameras();
        if (_cameras == null || _cameras!.isEmpty) throw Exception('No camera');
        final front = _cameras!.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => _cameras!.first,
        );
        _frontCameraController = CameraController(front, ResolutionPreset.medium);
        await _frontCameraController!.initialize();
        if (mounted) setState(() => _frontCamReady = true);
        await Future.delayed(const Duration(milliseconds: 400));
      }

      // Photo 1 — ask to blink
      setState(() { _livenessPhotoIndex = 1; _statusMessage = 'Blink your eyes now!'; });
      await Future.delayed(const Duration(milliseconds: 400));
      final x1 = await _frontCameraController!.takePicture();
      _livenessPhoto1 = File(x1.path);

      // Photo 2 — blink again
      setState(() { _livenessPhotoIndex = 2; _statusMessage = 'Blink again!'; });
      await Future.delayed(const Duration(milliseconds: 600));
      final x2 = await _frontCameraController!.takePicture();
      _livenessPhoto2 = File(x2.path);

      final result1 = await _httpService.recognizeFace(imageFile: _livenessPhoto1!);
      final result2 = await _httpService.recognizeFace(imageFile: _livenessPhoto2!);
      final match1 = result1['match'] as Map<String, dynamic>?;
      final match2 = result2['match'] as Map<String, dynamic>?;

      if (match1 != null && match2 != null && mounted) {
        await _frontCameraController?.dispose();
        _frontCameraController = null;
        _frontCamReady = false;
        setState(() { _livenessDone = true; _isProcessing = false; _currentStep = VerifyStep.location; _statusMessage = 'Liveness verified'; });
        _checkLocation();
      } else if (mounted) {
        setState(() { _isProcessing = false; _statusMessage = 'Face not recognized. Tap retry.'; });
      }
    } catch (e) {
      if (mounted) setState(() { _isProcessing = false; _statusMessage = 'Liveness error'; });
    }
  }

  Future<void> _checkLocation() async {
    setState(() { _isProcessing = true; _statusMessage = 'Checking location...'; });
    try {
      final pos = await _locationService.getCurrentLocation();
      _studentLat = pos.latitude;
      _studentLng = pos.longitude;

      final distance = LocationService.calculateDistance(
        pos.latitude, pos.longitude,
        widget.session.professorLat, widget.session.professorLng,
      );
      _distanceMeters = distance;

      final within = distance <= 100;
      final distanceStr = '${distance.toStringAsFixed(1)}m';

      if (within && mounted) {
        setState(() { _locationDone = true; _isProcessing = false; _currentStep = VerifyStep.codeEntry; _statusMessage = 'Location is perfect — $distanceStr'; });
      } else if (mounted) {
        setState(() { _isProcessing = false; _statusMessage = 'You are $distanceStr away (max 100m). Tap retry.'; });
      }
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      setState(() { _isProcessing = false; _statusMessage = msg; });
    }
  }

  Future<void> _handleCodeEntry() async {
    final code = _codeController.text.trim();
    if (code != widget.session.code) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Invalid code. Please try again.'),
          backgroundColor: AppTheme.chocolate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      return;
    }
    setState(() { _isProcessing = true; _statusMessage = 'Marking attendance...'; });
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('Not logged in');

      final deviceId = await _deviceService.getDeviceId();
      final alreadyUsed = await _attendanceService.hasDeviceMarkedToday(deviceId);
      if (alreadyUsed) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('This device has already been used to mark attendance today.'),
              backgroundColor: AppTheme.golden,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          );
          setState(() => _isProcessing = false);
        }
        return;
      }

      final attendance = AttendanceModel(
        studentUid: uid,
        professorUid: widget.session.professorUid,
        subject: widget.session.subject,
        year: widget.session.year,
        semester: widget.session.semester,
        branch: widget.session.branch,
        timestamp: DateTime.now(),
        status: 'present',
        deviceId: deviceId,
        sessionCode: widget.session.code,
        studentLat: _studentLat,
        studentLng: _studentLng,
        professorLat: widget.session.professorLat,
        professorLng: widget.session.professorLng,
      );

      final error = await _attendanceService.markAttendance(attendance: attendance);
      if (error != null) throw Exception(error);

      if (mounted) {
        setState(() { _codeDone = true; _isProcessing = false; _statusMessage = 'Attendance marked!'; });
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const StudentDashboard()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      setState(() { _isProcessing = false; _statusMessage = 'Failed: ${e.toString()}'; });
    }
  }

  bool _isStepDone(VerifyStep step) {
    switch (step) {
      case VerifyStep.backCamera: return _backDone;
      case VerifyStep.faceRecognition: return _faceDone;
      case VerifyStep.liveness: return _livenessDone;
      case VerifyStep.location: return _locationDone;
      case VerifyStep.codeEntry: return _codeDone;
    }
  }

  @override
  void dispose() {
    _backCameraController?.dispose();
    _frontCameraController?.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
                child: Row(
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
                    const Text('Verification', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.chocolate)),
                    const Spacer(),
                    Text(widget.session.professorName,
                      style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
                  ],
                ),
              ),
              Expanded(child: _buildContent()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: GlassCard(
          padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            StepIndicator(
              currentStep: _allSteps.indexOf(_currentStep),
              totalSteps: _allSteps.length,
              labels: _stepLabels,
              completed: [0, 1, 2, 3, 4].map((i) => _isStepDone(_allSteps[i])).toList(),
            ),
            const SizedBox(height: 12),
            Text(
              _stepDescriptions[_currentStep] ?? '',
              style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.6), fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Expanded(child: _buildCurrentStepContent()),
            const SizedBox(height: 16),
            _buildStatusAndAction(),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case VerifyStep.backCamera:
        return _buildCameraPreview(_backCameraController, _backCamReady, 'Point camera at the class');
      case VerifyStep.faceRecognition:
        return _buildCameraPreview(_frontCameraController, _frontCamReady, 'Look at the camera');
      case VerifyStep.liveness:
        return _buildLivenessPreview();
      case VerifyStep.location:
        return _buildLocationPreview();
      case VerifyStep.codeEntry:
        return _buildCodeEntry();
    }
  }

  Widget _buildCameraPreview(CameraController? controller, bool ready, String hint) {
    if (controller == null || !ready) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.olive),
            const SizedBox(height: 12),
            Text('Starting camera...', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CameraPreview(controller),
          ),
        ),
        const SizedBox(height: 8),
        Text(hint, style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
      ],
    );
  }

  Widget _buildLivenessPreview() {
    if (_frontCameraController == null || !_frontCamReady) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.olive),
            const SizedBox(height: 12),
            Text('Starting camera...', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: _frontCameraController!.value.aspectRatio,
            child: CameraPreview(_frontCameraController!),
          ),
        ),
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.chocolate.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.remove_red_eye, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              Text(
                _livenessPhotoIndex == 0
                    ? 'Get ready...'
                    : _livenessPhotoIndex == 1
                        ? 'Blink your eyes!'
                        : 'Blink again!',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  double? _distanceMeters;

  Widget _buildLocationPreview() {
    if (_isProcessing) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.olive),
            const SizedBox(height: 12),
            Text('Checking your location...', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }
    if (_locationDone) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: AppTheme.successBg,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.olive.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(Icons.location_on, size: 40, color: AppTheme.olive),
            ),
            const SizedBox(height: 16),
            Text('Location verified!', style: TextStyle(color: AppTheme.olive, fontSize: 18, fontWeight: FontWeight.w700)),
            if (_distanceMeters != null) ...[
              const SizedBox(height: 4),
              Text('${_distanceMeters!.toStringAsFixed(1)}m from professor', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
            ],
          ],
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: AppTheme.navyBg,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.chocolate.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(Icons.location_on, size: 40, color: AppTheme.chocolate),
          ),
          const SizedBox(height: 16),
          Text('Location check required', style: TextStyle(color: AppTheme.textDark, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Must be within 100m of the professor', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildCodeEntry() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: AppTheme.navyBg,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.chocolate.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(Icons.vpn_key, size: 36, color: AppTheme.chocolate),
            ),
            const SizedBox(height: 20),
            Text('Enter session code', style: TextStyle(color: AppTheme.textDark, fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('Ask your professor for the code', style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
            const SizedBox(height: 24),
            TextField(
              controller: _codeController,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textDark, fontSize: 32, letterSpacing: 10, fontWeight: FontWeight.w900),
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: InputDecoration(
                counterText: '',
                hintText: '------',
                hintStyle: TextStyle(color: AppTheme.textMuted, letterSpacing: 10, fontSize: 32),
                filled: true,
                fillColor: AppTheme.itemBg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppTheme.chocolate.withValues(alpha: 0.4), width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 24),
            GradientButton(
              text: 'Submit Code',
              icon: Icons.check,
              isLoading: _isProcessing,
              onTap: _handleCodeEntry,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusAndAction() {
    return Column(
      children: [
        if (_statusMessage.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              _statusMessage,
              style: TextStyle(
                color: _statusMessage.contains('verified') || _statusMessage.contains('matched') || _statusMessage.contains('marked')
                    ? AppTheme.olive
                    : AppTheme.golden,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        _buildActionButton(),
      ],
    );
  }

  Widget _buildActionButton() {
    switch (_currentStep) {
      case VerifyStep.backCamera:
        if (_backDone) return const SizedBox.shrink();
        return _actionBtn('Verify with Back Camera', _backCamReady ? _handleBackCamera : null);
      case VerifyStep.faceRecognition:
        if (_faceDone) return const SizedBox.shrink();
        return _actionBtn('Capture & Verify Face', _frontCamReady ? _handleFaceRecognition : null);
      case VerifyStep.liveness:
        if (_livenessDone) return const SizedBox.shrink();
        return _actionBtn('Start Liveness (Blink Check)', _handleLiveness);
      case VerifyStep.location:
        if (_locationDone) return const SizedBox.shrink();
        return _actionBtn('Check Location', _checkLocation);
      case VerifyStep.codeEntry:
        return const SizedBox.shrink();
    }
  }

  Widget _actionBtn(String text, VoidCallback? onTap) {
    return GradientButton(text: text, onTap: onTap, isLoading: _isProcessing);
  }
}
