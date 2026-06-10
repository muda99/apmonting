import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class StuntingDetectionScreen extends StatefulWidget {
  const StuntingDetectionScreen({super.key});

  @override
  State<StuntingDetectionScreen> createState() =>
      _StuntingDetectionScreenState();
}

class _StuntingDetectionScreenState extends State<StuntingDetectionScreen> {
  String? selectedPasienId;
  String? selectedNama;
  DateTime? tanggalLahir;
  int umurBulan = 0;

  double? zScoreBB;
  double? zScoreTB;

  final tinggiController = TextEditingController();
  final beratController = TextEditingController();
  final umurController = TextEditingController();

  String hasilStunting = '';
  String hasilUnderweight = '';
  bool isLoading = false;

  String? rumusBB, rumusTB;
  double? medianBB, sdBB, medianTB, sdTB;

  Future<void> _showPasienPopup() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SearchPasienBottomSheet(
        onSelected: (pasien) {
          setState(() {
            selectedPasienId = pasien['pasien_id'];
            selectedNama = pasien['nama'];
            tanggalLahir = DateTime.parse(pasien['tanggal_lahir']);
            umurBulan = _hitungUmurBulan(tanggalLahir!);
            umurController.text = umurBulan.toString();
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  int _hitungUmurBulan(DateTime lahir) {
    final now = DateTime.now();
    int bulan = (now.year - lahir.year) * 12 + (now.month - lahir.month);
    if (now.day < lahir.day) bulan -= 1;
    return bulan;
  }

  Future<void> _checkZScore() async {
    if (selectedPasienId == null ||
        tinggiController.text.isEmpty ||
        beratController.text.isEmpty) {
      _showDialog("Lengkapi data terlebih dahulu");
      return;
    }

    setState(() => isLoading = true);

    final url = Uri.parse('https://kithadev.my.id/monting/api/hitung_zscore');

    try {
      final response = await http.post(
        url,
        body: {
          'id_pasien': selectedPasienId!,
          'tinggi_badan': tinggiController.text,
          'berat_badan': beratController.text,
        },
      );

      final data = jsonDecode(response.body);

      if (data.containsKey('error')) {
        _showDialog("Gagal: ${data['error']}");
        return;
      }

      setState(() {
        hasilStunting = data['kategori_tb'];
        hasilUnderweight = data['kategori_bb'];
        zScoreBB = (data['z_bb'] is double)
            ? data['z_bb']
            : double.tryParse(data['z_bb'].toString()) ?? 0.0;
        zScoreTB = (data['z_tb'] is double)
            ? data['z_tb']
            : double.tryParse(data['z_tb'].toString()) ?? 0.0;
        rumusBB = data['rumus_bb'];
        rumusTB = data['rumus_tb'];
        medianBB = double.tryParse(data['median_bb'].toString());
        sdBB = double.tryParse(data['sd_bb'].toString());
        medianTB = double.tryParse(data['median_tb'].toString());
        sdTB = double.tryParse(data['sd_tb'].toString());
      });
    } catch (e) {
      _showDialog("Terjadi kesalahan saat menghitung Z-Score");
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
              onPressed: () => Navigator.pop(context), child: const Text("OK"))
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DETEKSI STUNTING'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        leading: BackButton(color: Colors.black),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Image.asset('assets/images/logo.png', height: 100),
          const SizedBox(height: 12),
          Center(
            child: InkWell(
              onTap: _showPasienPopup,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    selectedNama ?? "NAMA",
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Icon(Icons.keyboard_arrow_down),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('UMUR'),
              Text('TINGGI BADAN'),
              Text('BERAT BADAN'),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _inputWithUnit(umurController, "bulan",
                  enabled: false, width: 90),
              const SizedBox(width: 8),
              _inputWithUnit(tinggiController, "cm", width: 90),
              const SizedBox(width: 8),
              _inputWithUnit(beratController, "kg", width: 90),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              children: [
                const Text("HASIL STUNTING",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                if (zScoreTB != null)
                  Text("Z-Score TB: ${zScoreTB!.toStringAsFixed(2)}",
                      style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 4),
                Text(hasilStunting,
                    style: const TextStyle(fontSize: 14),
                    textAlign: TextAlign.center),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              children: [
                const Text("HASIL UNDERWEIGHT",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                if (zScoreBB != null)
                  Text("Z-Score BB: ${zScoreBB!.toStringAsFixed(2)}",
                      style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 4),
                Text(hasilUnderweight,
                    style: const TextStyle(fontSize: 14),
                    textAlign: TextAlign.center),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (rumusTB != null || rumusBB != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                border: Border.all(color: Colors.teal),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "📐 PERHITUNGAN RUMUS Z-SCORE",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Rumus Z-Score Tinggi Badan
                  if (rumusTB != null) ...[
                    const Text("🔹 Z-Score Tinggi Badan (TB)",
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text("• Rumus: Z = (TB - Median) / SD"),
                    Text(
                        "• Perhitungan: (${tinggiController.text} - $medianTB) / $sdTB"),
                    if (zScoreTB != null)
                      Text(
                          "• Hasil Z-Score TB: ${zScoreTB!.toStringAsFixed(2)}"),
                    Text("• Kategori TB: $hasilStunting"),
                    const Divider(height: 24, color: Colors.teal),
                  ],

                  // Rumus Z-Score Berat Badan
                  if (rumusBB != null) ...[
                    const Text("🔹 Z-Score Berat Badan (BB)",
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text("• Rumus: Z = (BB - Median) / SD"),
                    Text(
                        "• Perhitungan: (${beratController.text} - $medianBB) / $sdBB"),
                    if (zScoreBB != null)
                      Text(
                          "• Hasil Z-Score BB: ${zScoreBB!.toStringAsFixed(2)}"),
                    Text("• Kategori BB: $hasilUnderweight"),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoading ? null : _checkZScore,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: Colors.teal,
              ),
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("CHECK", style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    tinggiController.dispose();
    beratController.dispose();
    umurController.dispose();
    super.dispose();
  }

  Widget _inputWithUnit(TextEditingController controller, String unit,
      {bool enabled = true, double width = 80}) {
    return SizedBox(
      width: width,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
          ),
          const SizedBox(width: 4),
          Text(unit, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class SearchPasienBottomSheet extends StatefulWidget {
  final Function(Map pasien) onSelected;
  const SearchPasienBottomSheet({super.key, required this.onSelected});

  @override
  State<SearchPasienBottomSheet> createState() =>
      _SearchPasienBottomSheetState();
}

class _SearchPasienBottomSheetState extends State<SearchPasienBottomSheet> {
  List pasienList = [];
  bool isLoading = false;
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchPasien("");
  }

  Future<void> _fetchPasien(String nama) async {
    setState(() => isLoading = true);
    final url = Uri.parse('https://kithadev.my.id/monting/api/list_pasien');
    var request = http.MultipartRequest('POST', url);
    request.fields['nama'] = nama;

    try {
      final response = await request.send();
      final res = await http.Response.fromStream(response);
      final data = jsonDecode(res.body);

      if (data['status'] == 'success') {
        setState(() {
          pasienList = data['data'];
        });
      }
    } catch (_) {
      pasienList = [];
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(16),
        height: 400,
        child: Column(
          children: [
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Cari nama pasien...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {
                    _fetchPasien(searchController.text);
                  },
                ),
              ),
              onSubmitted: (value) {
                _fetchPasien(value);
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : pasienList.isEmpty
                      ? const Center(child: Text('Pasien tidak ditemukan.'))
                      : ListView.builder(
                          itemCount: pasienList.length,
                          itemBuilder: (context, index) {
                            final pasien = pasienList[index];
                            return ListTile(
                              title: Text(pasien['nama']),
                              subtitle:
                                  Text('Lahir: ${pasien['tanggal_lahir']}'),
                              onTap: () => widget.onSelected(pasien),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
