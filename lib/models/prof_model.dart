class ProfModel {
  String? uid;
  String name;
  int age;
  String phone;
  List<int> years;
  List<int> semesters;
  List<String> branches;
  List<String> subjects;
  String email;

  ProfModel({
    this.uid,
    required this.name,
    required this.age,
    required this.phone,
    required this.years,
    required this.semesters,
    required this.branches,
    required this.subjects,
    required this.email,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'age': age,
      'phone': phone,
      'years': years,
      'semesters': semesters,
      'branches': branches,
      'subjects': subjects,
      'email': email,
    };
  }

  factory ProfModel.fromMap(Map<String, dynamic> map, String uid) {
    return ProfModel(
      uid: uid,
      name: map['name'] ?? '',
      age: map['age'] ?? 0,
      phone: map['phone'] ?? '',
      years: List<int>.from(map['years'] ?? []),
      semesters: List<int>.from(map['semesters'] ?? []),
      branches: List<String>.from(map['branches'] ?? []),
      subjects: List<String>.from(map['subjects'] ?? []),
      email: map['email'] ?? '',
    );
  }
}
