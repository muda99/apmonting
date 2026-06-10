import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class EditPasienPage extends StatefulWidget {
  final Map pasien; // kirim data pasien dari list

  const EditPasienPage({super.key, required this.pasien});

  @override
  State<EditPasienPage> createState() => _EditPasienPageState();
}

class _EditPasienPageState extends State<EditPasienPage> {
  final namaController = TextEditingController();
  final ortuController = TextEditingController();
  final alamatController = TextEditingController();
  final tanggalLahirController = TextEditingController();

  String? selectedGender;
  DateTime? selectedDate;
  bool isLoading = false;
  String? selectedProvinsi, selectedKota, selectedKecamatan, selectedDesa;
  List provinsiList = [], kotaList = [], kecamatanList = [], desaList = [];

  @override
  void initState() {
    super.initState();

    // prefill data pasien
    namaController.text = widget.pasien['nama'] ?? '';
    ortuController.text = widget.pasien['nama_ortu'] ?? '';
    alamatController.text = widget.pasien['alamat'] ?? '';
    tanggalLahirController.text = widget.pasien['tanggal_lahir'] ?? '';
    selectedGender = widget.pasien['jenis_kelamin'];

    selectedProvinsi = widget.pasien['id_provinsi'];
    selectedKota = widget.pasien['id_kota'];
    selectedKecamatan = widget.pasien['id_kecamatan'];
    selectedDesa = widget.pasien['id_desa'];

    fetchProvinsi();
  }

  // ambil data provinsi
  Future<void> fetchProvinsi() async {
    final response = await http.get(Uri.parse("https://kithadev.my.id/monting/api/get_provinsi"));
    final data = jsonDecode(response.body);
    if (data['status'] == 'success') {
      setState(() => provinsiList = data['data']);
      if (selectedProvinsi != null) fetchKota(selectedProvinsi!);
    }
  }

  Future<void> fetchKota(String provinsiId) async {
    final response = await http.post(
      Uri.parse("https://kithadev.my.id/monting/api/get_kota"),
      body: {"id_provinsi": provinsiId},
    );
    final data = jsonDecode(response.body);
    if (data['status'] == 'success') {
      setState(() => kotaList = data['data']);
      if (selectedKota != null) fetchKecamatan(selectedKota!);
    }
  }

  Future<void> fetchKecamatan(String kotaId) async {
    final response = await http.post(
      Uri.parse("https://kithadev.my.id/monting/api/get_kecamatan"),
      body: {"id_kota": kotaId},
    );
    final data = jsonDecode(response.body);
    if (data['status'] == 'success') {
      setState(() => kecamatanList = data['data']);
      if (selectedKecamatan != null) fetchDesa(selectedKecamatan!);
    }
  }

  Future<void> fetchDesa(String kecamatanId) async {
    final response = await http.post(
      Uri.parse("https://kithadev.my.id/monting/api/get_desa"),
      body: {"id_kecamatan": kecamatanId},
    );
    final data = jsonDecode(response.body);
    if (data['status'] == 'success') {
      setState(() => desaList = data['data']);
    }
  }

  Future<void> updatePasien() async {
    if (namaController.text.isEmpty ||
        ortuController.text.isEmpty ||
        alamatController.text.isEmpty ||
        selectedGender == null ||
        tanggalLahirController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lengkapi semua data")),
      );
      return;
    }

    setState(() => isLoading = true);

    final url = Uri.parse('https://kithadev.my.id/monting/api/edit_pasien');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "pasien_id": widget.pasien['pasien_id'],
        "nama": namaController.text,
        "jenis_kelamin": selectedGender,
        "tanggal_lahir": tanggalLahirController.text,
        "nama_ortu": ortuController.text,
        "alamat": alamatController.text,
        "id_provinsi": selectedProvinsi,
        "id_kota": selectedKota,
        "id_kecamatan": selectedKecamatan,
        "id_desa": selectedDesa,
      }),
    );

    final data = jsonDecode(response.body);
    setState(() => isLoading = false);

    if (data['status'] == "Data pasien berhasil diperbarui") {
      Navigator.pop(context, true); // balik ke list, refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal update: ${data['error'] ?? data['status']}")),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(widget.pasien['tanggal_lahir'] ?? '') ?? DateTime(2020),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
        tanggalLahirController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("EDIT DATA PASIEN")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            _buildTextField("NAMA ANAK", namaController),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedGender,
              items: const [
                DropdownMenuItem(value: "L", child: Text("Laki-laki")),
                DropdownMenuItem(value: "P", child: Text("Perempuan")),
              ],
              onChanged: (value) => setState(() => selectedGender = value),
              decoration: const InputDecoration(
                labelText: "JENIS KELAMIN",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            _buildTextField("NAMA ORANG TUA", ortuController),
            const SizedBox(height: 12),
            TextFormField(
              controller: tanggalLahirController,
              readOnly: true,
              onTap: _pickDate,
              decoration: const InputDecoration(
                labelText: "TANGGAL LAHIR",
                suffixIcon: Icon(Icons.calendar_today),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // dropdown wilayah (sama seperti tambah pasien)
            DropdownButtonFormField(
              value: selectedProvinsi,
              items: provinsiList.map<DropdownMenuItem<String>>((item) {
                return DropdownMenuItem(
                  value: item['provinsi_id'],
                  child: Text(item['nama_provinsi']),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => selectedProvinsi = val);
                fetchKota(val!);
              },
              decoration: const InputDecoration(
                labelText: "PROVINSI",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField(
              value: selectedKota,
              items: kotaList.map<DropdownMenuItem<String>>((item) {
                return DropdownMenuItem(
                  value: item['kota_id'],
                  child: Text(item['kota_nama']),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => selectedKota = val);
                fetchKecamatan(val!);
              },
              decoration: const InputDecoration(
                labelText: "KOTA",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField(
              value: selectedKecamatan,
              items: kecamatanList.map<DropdownMenuItem<String>>((item) {
                return DropdownMenuItem(
                  value: item['kecamatan_id'],
                  child: Text(item['nama_kecamatan']),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => selectedKecamatan = val);
                fetchDesa(val!);
              },
              decoration: const InputDecoration(
                labelText: "KECAMATAN",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField(
              value: selectedDesa,
              items: desaList.map<DropdownMenuItem<String>>((item) {
                return DropdownMenuItem(
                  value: item['desa_id'],
                  child: Text(item['nama_desa']),
                );
              }).toList(),
              onChanged: (val) => setState(() => selectedDesa = val),
              decoration: const InputDecoration(
                labelText: "DESA",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            _buildTextField("ALAMAT", alamatController),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: isLoading ? null : updatePasien,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("UPDATE", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => controller.clear(),
        ),
        border: const OutlineInputBorder(),
      ),
    );
  }
}
