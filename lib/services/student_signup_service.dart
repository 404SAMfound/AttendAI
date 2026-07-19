import '../models/student_model.dart';
import 'device_service.dart';
import 'firestore_service.dart';

class StudentSignupService {
  final DeviceService _deviceService = DeviceService();
  final FirestoreService _firestoreService = FirestoreService();

  // Student ka data Firestore mein save karta hai
  Future<String?> signupStudent(StudentModel student) async {
    try {
      // Phone ka device ID le kar student model mein set karo
      final deviceId = await _deviceService.getDeviceId();
      student.deviceId = deviceId;

      // Firestore mein 'students' collection mein save karo
      final uid = student.uid;
      if (uid == null) return 'User ID not found';

      await _firestoreService.setData(
        collection: 'students',
        docId: uid,
        data: student.toMap(),
      );

      return null; // sab sahi hai
    } catch (e) {
      return e.toString(); // error message
    }
  }
}
