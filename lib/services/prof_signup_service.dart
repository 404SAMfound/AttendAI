import '../models/prof_model.dart';
import 'firestore_service.dart';

class ProfSignupService {
  final FirestoreService _firestoreService = FirestoreService();

  // Professor ka data Firestore mein save karta hai
  Future<String?> signupProfessor(ProfModel professor) async {
    try {
      final uid = professor.uid;
      if (uid == null) return 'User ID not found';

      await _firestoreService.setData(
        collection: 'professors',
        docId: uid,
        data: professor.toMap(),
      );

      return null; // sab sahi hai
    } catch (e) {
      return e.toString(); // error message
    }
  }
}
