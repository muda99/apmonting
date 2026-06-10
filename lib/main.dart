import 'package:apmonting/WelcomeScreen.dart';
import 'package:apmonting/main_menu.dart';
import 'package:apmonting/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp( MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'APMONTING',
       debugShowCheckedModeBanner: false,
      home: FutureBuilder<String?>(
        future: _getUserId(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.data != null) {
            return MainMenu(); // Ganti sesuai kebutuhan
          } else {
            return const WelcomeScreen();
          }
        },
      ),
    );
  }

  Future<String?> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id');
  }
}

