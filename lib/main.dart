import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'firebase_options.dart';
import 'auth/auth_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final remoteConfig = FirebaseRemoteConfig.instance;
  await remoteConfig.setDefaults(const {
    'backend_url': 'https://tidbit-unending-enzyme.ngrok-free.dev',
  });
  await remoteConfig.fetchAndActivate();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const AuthScreen(),
      builder: (context, child) {
        return Container(
          color: AppTheme.creamBg,
          child: Stack(
            children: [
              // Top-right cream rounded rect (glass)
              Positioned(
                top: -100,
                right: -60,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
                  child: Transform.rotate(
                    angle: 0.3,
                    child: Container(
                      width: 240,
                      height: 200,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFDF0).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(80),
                      ),
                    ),
                  ),
                ),
              ),
              // Bottom-left baby pink circle (glass)
              Positioned(
                bottom: -120,
                left: -80,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 55, sigmaY: 55),
                  child: Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFFE0EC).withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
              // Top-left ivory blob (glass)
              Positioned(
                top: 40,
                left: -60,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8F0).withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(70),
                    ),
                  ),
                ),
              ),
              // Mid-right sky blue rounded rect (glass)
              Positioned(
                top: 200,
                right: -50,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 45, sigmaY: 45),
                  child: Container(
                    width: 200,
                    height: 150,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4E8F0).withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(60),
                    ),
                  ),
                ),
              ),
              // Bottom-right light green blob (glass)
              Positioned(
                bottom: 60,
                right: -40,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F5E9).withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                ),
              ),
              // Mid-left soft yellow circle (glass)
              Positioned(
                top: 320,
                left: -50,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 35, sigmaY: 35),
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFFF9C4).withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
              child!,
            ],
          ),
        );
      },
    );
  }
}
