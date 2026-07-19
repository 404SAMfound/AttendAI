class AttendanceModel {
  String? id;
  String studentUid;
  String professorUid;
  String subject;
  int year;
  int semester;
  String branch;
  DateTime timestamp;
  String status; // present / absent
  String deviceId;
  String sessionCode;
  double? studentLat;
  double? studentLng;
  double? professorLat;
  double? professorLng;

  AttendanceModel({
    this.id,
    required this.studentUid,
    required this.professorUid,
    required this.subject,
    required this.year,
    required this.semester,
    required this.branch,
    required this.timestamp,
    required this.status,
    required this.deviceId,
    required this.sessionCode,
    this.studentLat,
    this.studentLng,
    this.professorLat,
    this.professorLng,
  });

  Map<String, dynamic> toMap() {
    return {
      'studentUid': studentUid,
      'professorUid': professorUid,
      'subject': subject,
      'year': year,
      'semester': semester,
      'branch': branch,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
      'deviceId': deviceId,
      'sessionCode': sessionCode,
      'studentLat': studentLat,
      'studentLng': studentLng,
      'professorLat': professorLat,
      'professorLng': professorLng,
    };
  }

  factory AttendanceModel.fromMap(Map<String, dynamic> map, String id) {
    return AttendanceModel(
      id: id,
      studentUid: map['studentUid'] ?? '',
      professorUid: map['professorUid'] ?? '',
      subject: map['subject'] ?? '',
      year: map['year'] ?? 1,
      semester: map['semester'] ?? 1,
      branch: map['branch'] ?? '',
      timestamp: DateTime.parse(map['timestamp'] ?? DateTime.now().toIso8601String()),
      status: map['status'] ?? 'present',
      deviceId: map['deviceId'] ?? '',
      sessionCode: map['sessionCode'] ?? '',
      studentLat: map['studentLat'],
      studentLng: map['studentLng'],
      professorLat: map['professorLat'],
      professorLng: map['professorLng'],
    );
  }
}
