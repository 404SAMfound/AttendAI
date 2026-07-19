class StudentModel {
  String? uid;         // Firebase ka unique user ID
  String firstName;    // student ka pehla naam
  String lastName;     // student ka aakhri naam
  String rollNo;       // roll number
  String branch;       // branch (CSE, ECE...)
  int year;            // year (1-4)
  int semester;        // semester (1-8)
  String email;
  String gender;       // Male/Female/Other
  String? deviceId;    // phone ka unique ID - ek device ek student

  StudentModel({
    this.uid,
    required this.firstName,
    required this.lastName,
    required this.rollNo,
    required this.branch,
    required this.year,
    required this.semester,
    required this.email,
    required this.gender,
    this.deviceId,
  });

  // Firestore mein save karne k liye data ko map mein convert karta hai
  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'rollNo': rollNo,
      'branch': branch,
      'year': year,
      'semester': semester,
      'email': email,
      'gender': gender,
      'deviceId': deviceId,
    };
  }

  // Firestore se data utha kar model banata hai
  factory StudentModel.fromMap(Map<String, dynamic> map, String uid) {
    return StudentModel(
      uid: uid,
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      rollNo: map['rollNo'] ?? '',
      branch: map['branch'] ?? '',
      year: map['year'] ?? 1,
      semester: map['semester'] ?? 1,
      email: map['email'] ?? '',
      gender: map['gender'] ?? '',
      deviceId: map['deviceId'],
    );
  }
}
