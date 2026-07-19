class SessionModel {
  String code;
  String professorUid;
  String professorName;
  String branch;
  int year;
  int semester;
  String subject;
  double professorLat;
  double professorLng;
  DateTime createdAt;
  DateTime expiresAt;
  bool active;

  SessionModel({
    required this.code,
    required this.professorUid,
    required this.professorName,
    required this.branch,
    required this.year,
    required this.semester,
    required this.subject,
    required this.professorLat,
    required this.professorLng,
    required this.createdAt,
    required this.expiresAt,
    this.active = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'professorUid': professorUid,
      'professorName': professorName,
      'branch': branch,
      'year': year,
      'semester': semester,
      'subject': subject,
      'professorLat': professorLat,
      'professorLng': professorLng,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'active': active,
    };
  }

  factory SessionModel.fromMap(Map<String, dynamic> map) {
    return SessionModel(
      code: map['code'] ?? '',
      professorUid: map['professorUid'] ?? '',
      professorName: map['professorName'] ?? '',
      branch: map['branch'] ?? '',
      year: map['year'] ?? 1,
      semester: map['semester'] ?? 1,
      subject: map['subject'] ?? '',
      professorLat: (map['professorLat'] ?? 0.0).toDouble(),
      professorLng: (map['professorLng'] ?? 0.0).toDouble(),
      createdAt: DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
      expiresAt: DateTime.parse(map['expiresAt'] ?? DateTime.now().toIso8601String()),
      active: map['active'] ?? true,
    );
  }
}
