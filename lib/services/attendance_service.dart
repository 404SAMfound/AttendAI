import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_model.dart';
import 'device_service.dart';
import 'firestore_service.dart';

class AttendanceService {
  final DeviceService _deviceService = DeviceService();
  final FirestoreService _firestoreService = FirestoreService();

  /// Check if this device has already marked attendance for any session today
  Future<bool> hasDeviceMarkedToday(String deviceId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final records = await _firestoreService.queryDocuments(
      collection: 'attendance',
      field: 'deviceId',
      isEqualTo: deviceId,
    );

    for (final record in records) {
      final ts = DateTime.parse(record['timestamp'] ?? '');
      if (ts.isAfter(startOfDay) && ts.isBefore(endOfDay)) {
        return true;
      }
    }
    return false;
  }

  /// Mark attendance for a student
  Future<String?> markAttendance({
    required AttendanceModel attendance,
  }) async {
    try {
      final deviceId = await _deviceService.getDeviceId();
      attendance.deviceId = deviceId;

      final alreadyMarked = await hasDeviceMarkedToday(deviceId);
      if (alreadyMarked) {
        return 'This device has already been used to mark attendance today.';
      }

      final docRef = FirebaseFirestore.instance
          .collection('attendance')
          .doc();

      attendance.id = docRef.id;
      await docRef.set(attendance.toMap());

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Get all attendance records for a student (sorted client-side to avoid composite index)
  Stream<List<AttendanceModel>> streamStudentAttendance(String studentUid) {
    return FirebaseFirestore.instance
        .collection('attendance')
        .where('studentUid', isEqualTo: studentUid)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => AttendanceModel.fromMap(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return list;
        });
  }

  /// Get all attendance records for a professor's session (sorted client-side)
  Stream<List<AttendanceModel>> streamSessionAttendance(String sessionCode) {
    return FirebaseFirestore.instance
        .collection('attendance')
        .where('sessionCode', isEqualTo: sessionCode)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => AttendanceModel.fromMap(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          return list;
        });
  }

  /// Get attendance count and percentage for a student
  Future<Map<String, dynamic>> getStudentStats(String studentUid) async {
    final records = await _firestoreService.queryDocuments(
      collection: 'attendance',
      field: 'studentUid',
      isEqualTo: studentUid,
    );

    final total = records.length;
    final present = records.where((r) => r['status'] == 'present').length;
    final percentage = total > 0 ? (present / total) * 100 : 0.0;

    return {
      'total': total,
      'present': present,
      'percentage': percentage,
    };
  }
}
