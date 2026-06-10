import 'dart:convert';
import 'package:apmonting/main_menu.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool agreeTerms = false;
  bool isLoading = false;
  bool obscurePassword = true;

  Future<void> login() async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/login');
    final username = phoneController.text.trim();
    final password = passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      _showDialog("Harap isi nomor handphone dan password.");
      return;
    }

    setState(() => isLoading = true);

    try {
      var request = http.MultipartRequest('POST', url);
      request.fields['username'] = username;
      request.fields['password'] = password;

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final data = jsonDecode(response.body);

      if (data['status'] == 'success') {
        // Simpan user_id ke SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_id', data['user_id'].toString());
        await prefs.setString('level', data['level']);

        if (!mounted) return;
        // Navigator.pushReplacement(
        //   context,
        //   MaterialPageRoute(builder: (_) => const MainMenu()),
        // );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainMenu()),
          (route) => false,
        );
      } else {
        _showDialog(data['message'] ?? 'Login gagal.');
      }
    } catch (e) {
      _showDialog('Gagal terhubung ke server: ${e.toString()}');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _showDialog(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text("OK")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              size: 18, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text('Log in',
            style: TextStyle(color: Colors.black87, fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Image.asset(
                  'assets/images/logo.png', //C:\aplikasi\add_job\apmonting\assets\images\logo.png
                  height: 200,
                ),
              ),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.name,
                decoration: InputDecoration(
                  labelText: 'Username',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.cancel_rounded),
                    onPressed: () => phoneController.clear(),
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => obscurePassword = !obscurePassword),
                      ),
                    ],
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Checkbox(
                    value: agreeTerms,
                    onChanged: (value) =>
                        setState(() => agreeTerms = value ?? false),
                  ),
                  const Expanded(
                    child: Text(
                      'Saya telah membaca dan menyetujui ketentuan Perjanjian Pengguna',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: agreeTerms && !isLoading ? login : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF93F6F1), // Sesuai desain
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text("MASUK", style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
