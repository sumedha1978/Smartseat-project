// import 'dart:convert';
//
// import 'package:flutter/material.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// class UserProfileScreen extends StatelessWidget {
//   final String? name;
//   final String? email;
//   final String? username;
//   final int? age;
//   final String? gender;
//
//   const UserProfileScreen({
//     Key? key,
//     this.name,
//     this.email,
//     this.username,
//     this.age,
//     this.gender,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final textColor = isDark ? Colors.white : Colors.black87;
//
//     return Scaffold(
//       backgroundColor: isDark ? const Color(0xFF0C2438) : Colors.blueAccent,
//       appBar: AppBar(
//         title: const Text('User Profile'),
//         backgroundColor: isDark ? const Color(0xFF0C2438) : Colors.blueAccent,
//         centerTitle: true,
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(20.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Center(
//               child: CircleAvatar(
//                 radius: 50,
//                 backgroundColor: Colors.blueAccent,
//                 child: Text(
//                   (name != null && name!.isNotEmpty) ? name!.substring(0, 2).toUpperCase() : 'U',
//                   style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
//                 ),
//               ),
//             ),
//             const SizedBox(height: 20),
//             Text('Name:', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
//             Text(name ?? 'N/A', style: TextStyle(color: textColor, fontSize: 16)),
//             const SizedBox(height: 10),
//             Text('Email:', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
//             Text(email ?? 'N/A', style: TextStyle(color: textColor, fontSize: 16)),
//             const SizedBox(height: 10),
//             Text('Username:', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
//             Text(username ?? 'N/A', style: TextStyle(color: textColor, fontSize: 16)),
//             const SizedBox(height: 10),
//             Text('Age:', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
//             Text(age != null ? age.toString() : 'N/A', style: TextStyle(color: textColor, fontSize: 16)),
//             const SizedBox(height: 10),
//             Text('Gender:', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
//             Text(gender ?? 'N/A', style: TextStyle(color: textColor, fontSize: 16)),
//           ],
//         ),
//       ),
//     );
//   }
// }


import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  String? name, email, username, gender;
  int? age;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = await _secure.read(key: 'app:last_user_id');
    if (uid == null) return;

    final raw = await _secure.read(key: 'u:$uid:profile_full');
    if (raw == null) return;

    final data = jsonDecode(raw);

    setState(() {
      name = data['name'];
      email = data['email'];
      username = data['username'];
      age = data['age'];
      gender = data['gender'];
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0C2438) : Colors.blueAccent,
      appBar: AppBar(
        title: const Text('User Profile'),
        backgroundColor: isDark ? const Color(0xFF0C2438) : Colors.blueAccent,
        centerTitle: true,
      ),
      body: name == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.blueAccent,
                child: Text(
                  name!.substring(0, 2).toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _field("Name", name, textColor),
            _field("Email", email, textColor),
            _field("Username", username, textColor),
            _field("Age", age?.toString(), textColor),
            _field("Gender", gender, textColor),
          ],
        ),
      ),
    );
  }

  Widget _field(String title, String? value, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$title:",
            style: TextStyle(
                color: textColor, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          Text(
            value ?? "N/A",
            style: TextStyle(color: textColor, fontSize: 16),
          ),
        ],
      ),
    );
  }
}