import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/session_model.dart';
import 'firestore_service.dart';
import 'location_service.dart';

class SessionService {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();

  String _generateCode() {
    final rng = Random();
    return (rng.nextInt(900000) + 100000).toString();
  }

  Future<bool> hasActiveSession(String professorUid) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('sessions')
          .where('professorUid', isEqualTo: professorUid)
          .where('active', isEqualTo: true)
          .get();
      final now = DateTime.now();
      return snapshot.docs.any((doc) {
        final s = SessionModel.fromMap(doc.data());
        return s.expiresAt.isAfter(now);
      });
    } catch (e) {
      debugPrint('hasActiveSession error: $e');
      return false;
    }
  }

  Future<SessionModel?> createSession({
    required String professorName,
    required String branch,
    required int year,
    required int semester,
    required String subject,
  }) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('Not logged in');

      final hasActive = await hasActiveSession(uid);
      if (hasActive) {
        throw Exception('You already have an active session. Deactivate it first.');
      }

      Position position;
      try {
        position = await _locationService.getCurrentLocation();
      } catch (e) {
        throw Exception('Location access needed. Enable GPS and grant permission.');
      }

      final code = _generateCode();
      final now = DateTime.now();

      final session = SessionModel(
        code: code,
        professorUid: uid,
        professorName: professorName,
        branch: branch,
        year: year,
        semester: semester,
        subject: subject,
        professorLat: position.latitude,
        professorLng: position.longitude,
        createdAt: now,
        expiresAt: now.add(const Duration(minutes: 15)),
        active: true,
      );

      await _firestoreService.setData(
        collection: 'sessions',
        docId: code,
        data: session.toMap(),
      );

      return session;
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> deactivateSession(String code) async {
    await _firestoreService.updateData(
      collection: 'sessions',
      docId: code,
      data: {'active': false},
    );
  }

  Future<SessionModel?> getSession(String code) async {
    final data = await _firestoreService.getData(
      collection: 'sessions',
      docId: code,
    );
    if (data == null) return null;

    final session = SessionModel.fromMap(data);
    if (session.expiresAt.isBefore(DateTime.now())) {
      await deactivateSession(code);
      session.active = false;
    }
    return session;
  }

  Stream<SessionModel?> streamSession(String code) {
    return FirebaseFirestore.instance.collection('sessions').doc(code).snapshots().map((doc) {
      final data = doc.data();
      if (data == null) return null;
      return SessionModel.fromMap(data);
    });
  }

  Future<List<SessionModel>> getAllActiveSessions() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('sessions')
          .where('active', isEqualTo: true)
          .get();
      final now = DateTime.now();
      final sessions = snapshot.docs
          .map((doc) => SessionModel.fromMap(doc.data()))
          .where((s) => s.expiresAt.isAfter(now))
          .toList();
      sessions.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return sessions;
    } catch (_) {
      return [];
    }
  }

  Stream<List<SessionModel>> streamActiveSessions(String professorUid) {
    return FirebaseFirestore.instance
        .collection('sessions')
        .where('professorUid', isEqualTo: professorUid)
        .where('active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final now = DateTime.now();
          final sessions = snapshot.docs
              .map((doc) => SessionModel.fromMap(doc.data()))
              .where((s) => s.expiresAt.isAfter(now))
              .toList();
          sessions.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return sessions;
        });
  }

  Stream<List<SessionModel>> streamExpiredSessions(String professorUid) {
    return FirebaseFirestore.instance
        .collection('sessions')
        .where('professorUid', isEqualTo: professorUid)
        .snapshots()
        .map((snapshot) {
          final now = DateTime.now();
          final sessions = snapshot.docs
              .map((doc) => SessionModel.fromMap(doc.data()))
              .where((s) => s.expiresAt.isBefore(now) || !s.active)
              .toList();
          sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return sessions;
        });
  }
}
