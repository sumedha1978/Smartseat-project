class UserModel {
  final int id;
  final String? name;
  final String? email;
  final String? username;
  final int? age;
  final String? gender;

  UserModel({
    required this.id,
    this.name,
    this.email,
    this.username,
    this.age,
    this.gender,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? 0,
      name: json['name'],
      email: json['email'],
      username: json['username'],
      age: json['age'],
      gender: json['gender'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'username': username,
    'age': age,
    'gender': gender,
  };
}
