
import 'dart:convert';
import 'package:apmonting/WelcomeScreen.dart';
import 'package:apmonting/edit_user.dart';
import 'package:apmonting/tambah_user.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? userData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchUserProfil();
  }

  Future<void> fetchUserProfil() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');

    if (userId == null) {
      setState(() {
        isLoading = false;
      });
      return;
    }

    final response = await http.post(
      Uri.parse("https://kithadev.my.id/monting/api/user_profil"), // ganti dengan URL API Anda
      body: {"user_id": userId},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data["status"] == "success") {
        setState(() {
          userData = data["data"];
          isLoading = false;
        });
      }
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        backgroundColor:  Color(0xFF93F6F1),
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : userData == null
              ? const Center(child: Text("Data tidak ditemukan"))
              : ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.teal.shade100,
                          radius: 28,
                          child: const Icon(Icons.person, color: Colors.teal, size: 30),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userData!['nama_lengkap'] ?? "USER",
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              userData!['no_hp'] ?? "-",
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 30),
                    _buildTile(Icons.favorite_border, 'EDIT PROFIL', () async {
                       final prefs = await SharedPreferences.getInstance();
              final userId = prefs.getString('user_id');

              if (userId == null) {
                setState(() {
                  isLoading = false;
                });
                return;
              }
            final url = Uri.parse("https://kithadev.my.id/monting/api/user_profil");
            final response = await http.post(url, body: {
              "user_id": userId,
            });

            final data = jsonDecode(response.body);
            if (data['status'] == 'success') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TambahUserPage(
                    isEdit: true,
                    userData: data['data'], // ini sudah detail dari API
                  ),
                ),
              ).then((_) => fetchUserProfil()); // refresh setelah balik
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(data['message'] ?? "Gagal ambil detail user")),
              );
            }
          }),
                   
                    // _buildTile(Icons.lock_outline, 'KEAMANAN', () {}),
                    _buildTile(Icons.shield_outlined, 'PANDUAN', () {}),
                    _buildTile(Icons.info_outline, 'TENTANG', () {}),
                    const SizedBox(height: 8),
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: const Text('KELUAR', style: TextStyle(color: Colors.red)),
                      onTap: logout,
                    ),
                  ],
                ),
    );
  }

  ListTile _buildTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.black54),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

