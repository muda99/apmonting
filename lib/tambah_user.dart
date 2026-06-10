import 'dart:convert';
import 'package:apmonting/search_pasien_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;


class TambahUserPage extends StatefulWidget {
  final bool isEdit;
  final Map<String, dynamic>? userData;

  const TambahUserPage({
    super.key,
    this.isEdit = false,        // default tambah
    this.userData,              // kalau edit diisi dengan data user
  });

  @override
  State<TambahUserPage> createState() => _TambahUserPageState();
}

class _TambahUserPageState extends State<TambahUserPage> {
  final namaController = TextEditingController();
  final hpController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final nikController = TextEditingController();
  final teleponController = TextEditingController();
  final alamatController = TextEditingController();

  bool _obscurePassword = true;
  String? selectedLevel;
  Map? selectedPasien;

  Future<void> simpanUser() async {
    final url = widget.isEdit
    ? Uri.parse('https://kithadev.my.id/monting/api/edit_user/${widget.userData!['user_id']}')
    : Uri.parse('https://kithadev.my.id/monting/api/tambah_user');

    var request = http.MultipartRequest('POST', url);
    request.fields['nama_lengkap'] = namaController.text;
    request.fields['no_hp'] = hpController.text;
    request.fields['username'] = usernameController.text;
    request.fields['password'] = passwordController.text;
    request.fields['level'] = selectedLevel ?? '';

    // Jika wali, tambahkan field wali
    if (selectedLevel == "o") {
      if (selectedPasien == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Pilih pasien terlebih dahulu")),
        );
        return;
      }
      request.fields['id_pasien'] = selectedPasien!['pasien_id'].toString();
      request.fields['nik'] = nikController.text;
      request.fields['telepon'] = hpController.text;
      request.fields['alamat'] = alamatController.text;
    }

    final response = await request.send();
    final res = await http.Response.fromStream(response);
    final data = jsonDecode(res.body);

    if (data['status'] == "success") {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data['error'] ?? "Gagal menyimpan user")),
      );
    }
  }

  Future<void> deleteUser(int userId) async {
  final url = Uri.parse("https://kithadev.my.id/monting/api/delete_user/$userId");
  final response = await http.get(url);
  final data = jsonDecode(response.body);

  if (data['status'] == "success") {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("User berhasil dihapus")),
    );
    setState(() {
      // refresh list user
    });
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(data['error'] ?? "Gagal hapus user")),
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
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility_off : Icons.visibility,
            ),
            onPressed: () {
              setState(() {
                _obscurePassword = !_obscurePassword;
              });
            },
          ),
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
          DropdownMenuItem(value: "o", child: Text("WALI")),
          DropdownMenuItem(value: "a", child: Text("PETUGAS")),
          DropdownMenuItem(value: "p", child: Text("PENGAWAS")),
        ],
        onChanged: (val) => setState(() => selectedLevel = val),
      ),
    );
  }
  @override
void initState() {

  super.initState();
  if (widget.isEdit && widget.userData != null) {
    namaController.text = widget.userData!['nama_lengkap'];
    hpController.text = widget.userData!['no_hp'];
    usernameController.text = widget.userData!['username'];
    selectedLevel = widget.userData!['level'];

    if (selectedLevel == "o") {

      print(widget.userData);
      nikController.text = widget.userData!['nik'] ?? "";
      teleponController.text = widget.userData!['telepon'] ?? "";
      alamatController.text = widget.userData!['alamat'] ?? "";
      selectedPasien = {
        "pasien_id": widget.userData!['id_pasien'],
        "nama": widget.userData!['nama_pasien']
      };
    }
  }
}


@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: Text(widget.isEdit ? "EDIT USER" : "INPUT DATA USER"),
      actions: [
        if (widget.isEdit)
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text("Hapus User"),
                  content: const Text("Yakin ingin menghapus user ini?"),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text("BATAL"),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text("HAPUS"),
                    ),
                  ],
                ),
              );

              if (confirm == true) {
                await deleteUser(widget.userData!['user_id']);
                Navigator.pop(context, true); // balik & refresh list
              }
            },
          )
      ],
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        children: [
          _buildField("NAMA", namaController),
          _buildField("NOMOR HANDPHONE", hpController),
          _buildDropdownLevel(),
          _buildField("USERNAME", usernameController),
          _buildPasswordField(),

          // Tambahan khusus Wali
          if (selectedLevel == "o") ...[
            _buildField("NIK", nikController),
            _buildField("ALAMAT WALI", alamatController),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                final pasien = await showModalBottomSheet<Map>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => SearchPasienBottomSheet(
                    onSelected: (p) => Navigator.pop(context, p),
                  ),
                );
                if (pasien != null) {
                  setState(() {
                    selectedPasien = pasien;
                  });
                }
              },
              child: Text(selectedPasien == null
                  ? "PILIH PASIEN"
                  : "Pasien: ${selectedPasien!['nama']}"),
            ),
          ],

          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: simpanUser,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7CF6F0),
            ),
            child: Text(widget.isEdit ? "UPDATE" : "SIMPAN",
                style: const TextStyle(color: Colors.black)),
          ),
        ],
      ),
    ),
  );
}

}
