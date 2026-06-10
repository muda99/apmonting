import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class InputJenisMakananPage extends StatefulWidget {
  const InputJenisMakananPage({super.key});

  @override
  State<InputJenisMakananPage> createState() => _InputJenisMakananPageState();
}

class _InputJenisMakananPageState extends State<InputJenisMakananPage> {
  final namaController = TextEditingController();
  final satuanController = TextEditingController();
  final porsiController = TextEditingController();
  final energiController = TextEditingController();
  // final kaloriController = TextEditingController();
  final proteinController = TextEditingController();
  final lemakController = TextEditingController();
  final omega3Controller = TextEditingController();
  final omega6Controller = TextEditingController();
  final karboController = TextEditingController();
  final seratController = TextEditingController();
  final airController = TextEditingController();


  bool isSaving = false;

  Future<void> _launchURL() async {
    final Uri url = Uri.parse("https://nilaigizi.com/");

    // tampilkan loading dialog
    showDialog(
      context: context,
      barrierDismissible: false, // supaya tidak bisa ditutup manual
      builder: (BuildContext context) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      },
    );

    await Future.delayed(const Duration(seconds: 4)); // simulasi loading 2 detik

    Navigator.of(context).pop(); // tutup loading

    if (!await launchUrl(
      url,
      mode: LaunchMode.inAppWebView, // tampil seperti in-app browser
    )) {
      throw Exception("Gagal membuka $url");
    }
  }

  Future<void> simpanData() async {
    final nama = namaController.text.trim();
    final satuan = satuanController.text.trim();
    final jumlah = porsiController.text.trim();
    final energi = double.tryParse(energiController.text.trim());
    // final kalori = double.tryParse(kaloriController.text.trim());

    // if (nama.isEmpty || satuan.isEmpty || energi == null || kalori == null) {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('Harap lengkapi semua data dengan benar.')),
    //   );
    //   return;
    // }

    setState(() => isSaving = true);

    final url = Uri.parse('https://kithadev.my.id/monting/api/tambah_nutrisi');

    final response = await http.post(
      url,  
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "nama_nutrisi": nama,
        "satuan": satuan,
        "jumlah": jumlah,
        "energi_kal": energi, 
        "protein": double.tryParse(proteinController.text.trim()),
        "lemak_total": double.tryParse(lemakController.text.trim()),
        "omega_3": double.tryParse(omega3Controller.text.trim()),
        "omega_6": double.tryParse(omega6Controller.text.trim()),
        "karbohidrat": double.tryParse(karboController.text.trim()),
        "serat": double.tryParse(seratController.text.trim()),
        "air": double.tryParse(airController.text.trim()),
      }),
    );

    final data = jsonDecode(response.body);

    setState(() => isSaving = false);

    if (data['status'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Berhasil menambahkan makanan')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menambahkan makanan')),
      );
    }
  }

  Widget buildField({
    required String label,
    required TextEditingController controller,
    TextInputType type = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: type,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => controller.clear()),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("INPUT JENIS MAKANAN"), actions:[  IconButton(
              icon: const Icon(Icons.book),
              onPressed: () => { _launchURL()},
            ),]),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            buildField(label: "Nama Makanan", controller: namaController),
            buildField(label: "Satuan", controller: satuanController),
            buildField(label: "Porsi", controller: porsiController, type: TextInputType.number),
            buildField(label: "Energi", controller: energiController, type: TextInputType.number),
            buildField(label: "Protein (gr)", controller: proteinController, type: TextInputType.number),
            buildField(label: "Lemak Total (gr)", controller: lemakController, type: TextInputType.number),
            buildField(label: "Omega 3 (gr)", controller: omega3Controller, type: TextInputType.number),
            buildField(label: "Omega 6 (gr)", controller: omega6Controller, type: TextInputType.number),
            buildField(label: "Karbohidrat (gr)", controller: karboController, type: TextInputType.number),
            buildField(label: "Serat (gr)", controller: seratController, type: TextInputType.number),
            buildField(label: "Air (ml)", controller: airController, type: TextInputType.number),


            ElevatedButton(
              onPressed: isSaving ? null : simpanData,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7CF6F0), // warna cyan terang
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: isSaving
                  ? const CircularProgressIndicator(color: Colors.black)
                  : const Text(
                      "SIMPAN",
                      style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
