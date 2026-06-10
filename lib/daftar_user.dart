import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
class registrasi_user extends StatefulWidget {
  const registrasi_user({super.key});

  @override
  State<registrasi_user> createState() => _registrasi_userState();
}

class _registrasi_userState extends State<registrasi_user> {
  final namaController = TextEditingController();
  final hpController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? selectedLevel;

  Future<void> simpanUser() async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/tambah_user');
    var request = http.MultipartRequest('POST', url);
    request.fields['nama_lengkap'] = namaController.text;
    request.fields['no_hp'] = hpController.text;
    request.fields['username'] = usernameController.text;
    request.fields['password'] = passwordController.text;
    request.fields['level'] = 'o';

    final response = await request.send();
    final res = await http.Response.fromStream(response);
    final data = jsonDecode(res.body);

    if (data['status'] == "User berhasil ditambahkan") {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal menyimpan user")),
      );
    }
  }
 

Widget _buildPasswordField() {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextField(
      controller: passwordController,
      obscureText: _obscurePassword,
      decoration: InputDecoration(
        labelText: "PASSWORD",
        border: const OutlineInputBorder(),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
              ),
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
            ),
            // IconButton(
            //   icon: const Icon(Icons.close),
            //   onPressed: () => passwordController.clear(),
            // ),
          ],
        ),
      ),
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("INPUT DATA USER")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            _buildField("NAMA", namaController),
            _buildField("NOMOR HANDPHONE", hpController),
            // _buildDropdownLevel(),
            _buildField("USERNAME", usernameController),
           _buildPasswordField(),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: simpanUser,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7CF6F0),
              ),
              child: const Text("Daftar", style: TextStyle(color: Colors.black)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller,
      {bool obscureText = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => controller.clear(),
          ),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildDropdownLevel() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<String>(
        decoration: const InputDecoration(
          labelText: "AKSES",
          border: OutlineInputBorder(),
        ),
        value: selectedLevel,
        items: const [
          DropdownMenuItem(value: "w", child: Text("WALI")),
          DropdownMenuItem(value: "p", child: Text("PETUGAS")),
          DropdownMenuItem(value: "o", child: Text("PENGAWAS")),
        ],
        onChanged: (val) => setState(() => selectedLevel = val),
      ),
    );
  }
}
