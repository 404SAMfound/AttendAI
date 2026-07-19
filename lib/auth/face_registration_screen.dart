import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_widgets.dart';
import '../dashboard/student_dashboard.dart';
import '../services/http_service.dart';

class FaceRegistrationScreen extends StatefulWidget {
  final String studentUid;

  const FaceRegistrationScreen({super.key, required this.studentUid});

  @override
  State<FaceRegistrationScreen> createState() => _FaceRegistrationScreenState();
}

class _FaceRegistrationScreenState extends State<FaceRegistrationScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isCapturing = false;
  File? _capturedImage;
  bool _isUploading = false;
  final HttpService _httpService = HttpService();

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Camera error: ${e.toString()}'),
            backgroundColor: AppTheme.chocolate,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    }
  }

  Future<void> _captureImage() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    setState(() => _isCapturing = true);
    try {
      final xFile = await _cameraController!.takePicture();
      if (mounted) setState(() { _capturedImage = File(xFile.path); _isCapturing = false; });
    } catch (e) {
      setState(() => _isCapturing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Capture error: ${e.toString()}'),
            backgroundColor: AppTheme.chocolate,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    }
  }

  Future<void> _uploadFace() async {
    if (_capturedImage == null) return;
    setState(() => _isUploading = true);
    try {
      await _httpService.registerFace(
        studentUid: widget.studentUid,
        imageFile: _capturedImage!,
      );
      if (mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
          builder: (_) => const StudentDashboard(),
        ), (route) => false);
      }
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('No face detected') || msg.contains('no face')) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('No face detected! Ensure good lighting and retake.'),
              backgroundColor: AppTheme.golden,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          );
          _retakePhoto();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Upload failed: ${msg.replaceAll('Exception: ', '')}'),
              backgroundColor: AppTheme.chocolate,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _retakePhoto() {
    setState(() => _capturedImage = null);
  }

  @override
  void dispose() {
    _cameraController?.dispose();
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 6),
                const Text(
                  'Register Your Face',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.chocolate),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                  Text(
                    'Capture a clear photo of your face',
                    style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.8), fontSize: 15),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(28),
                    child: _capturedImage == null
                        ? _buildCameraWithGuidance()
                        : _buildPreview(),
                  ),
                ),
                const SizedBox(height: 16),
                if (_capturedImage == null)
                  _buildCaptureButton()
                else
                  _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCameraWithGuidance() {
    return Column(
      children: [
        Expanded(child: _buildCameraPreview()),
        const SizedBox(height: 10),
        _buildGuidance(),
      ],
    );
  }

  Widget _buildCameraPreview() {
    if (!_isCameraInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.olive),
      );
    }
    if (_cameras == null || _cameras!.isEmpty) {
      return Center(
        child: Text('No camera available', style: TextStyle(color: AppTheme.textMuted, fontSize: 16)),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: _cameraController!.value.aspectRatio,
        child: CameraPreview(_cameraController!),
      ),
    );
  }

  Widget _buildGuidance() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.navyBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.chocolate.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Tips for best results:', style: TextStyle(color: AppTheme.chocolate, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          _guidanceItem(Icons.wb_sunny, 'Good lighting on your face'),
          _guidanceItem(Icons.face, 'Face clearly visible, no obstructions'),
          _guidanceItem(Icons.center_focus_strong, 'Keep your face centered'),
        ],
      ),
    );
  }

  Widget _guidanceItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppTheme.chocolate.withValues(alpha: 0.6)),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.file(
                _capturedImage!,
                height: 250,
                width: 250,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconChip.present(size: 28, iconSize: 16),
            const SizedBox(width: 8),
            Text('Face captured! Upload or retake', style: TextStyle(color: AppTheme.chocolate, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 8),
        _buildGuidance(),
      ],
    );
  }

  Widget _buildCaptureButton() {
    return GradientButton(
      text: _isCapturing ? 'Capturing...' : 'Capture Face',
      icon: Icons.camera_alt,
      onTap: _isCapturing ? null : _captureImage,
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        GradientButton(
          text: _isUploading ? 'Uploading...' : 'Upload & Continue',
          icon: Icons.cloud_upload,
          isLoading: _isUploading,
          onTap: _uploadFace,
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _retakePhoto,
          child: Text(
            'Retake Photo',
            style: TextStyle(
              color: AppTheme.textDark.withValues(alpha: 0.7),
              fontSize: 15,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}
