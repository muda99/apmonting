import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StuntingDetectionScreen extends StatefulWidget {
  const StuntingDetectionScreen({super.key});

  @override
  State<StuntingDetectionScreen> createState() =>
      _StuntingDetectionScreenState();
}

enum InputMethod { manual, iot }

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

  // IoT
  InputMethod inputMethod = InputMethod.manual;
  final kodeUkurController = TextEditingController();

  String hasilStunting = '';
  String hasilUnderweight = '';
  bool isLoading = false;

  String? rumusBB, rumusTB;
  double? medianBB, sdBB, medianTB, sdTB;

  // === URLs ===
  final Uri urlHitungManual =
      Uri.parse('https://kithadev.my.id/monting/api/hitung_zscore');

  final Uri urlAmbilUkurTemp =
      Uri.parse('https://kithadev.my.id/monting/api/ambil_ukur_temp');

  final Uri urlHitungDariKode =
      Uri.parse('https://kithadev.my.id/monting/api/hitung_zscore_dari_kode');

  Future<void> _showPasienPopup() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SearchPasienBottomSheet(
        onSelected: (pasien) {
          setState(() {
            selectedPasienId = pasien['pasien_id']?.toString();
            selectedNama = pasien['nama']?.toString();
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

  // Reset hasil biar UI bersih tiap ganti mode / pasien / ambil data
  void _resetHasil() {
    setState(() {
      zScoreBB = null;
      zScoreTB = null;
      hasilStunting = '';
      hasilUnderweight = '';
      rumusBB = null;
      rumusTB = null;
      medianBB = null;
      sdBB = null;
      medianTB = null;
      sdTB = null;
    });
  }

  bool _isNumeric(String s) {
    return double.tryParse(s.replaceAll(',', '.')) != null;
  }

  String _normalizeNumber(String s) {
    // antisipasi user input "12,5"
    return s.replaceAll(',', '.').trim();
  }

  Future<void> _ambilDataDariTimbangan() async {
    if (kodeUkurController.text.trim().isEmpty) {
      _showDialog("Masukkan Kode Ukur terlebih dahulu");
      return;
    }

    final kode = kodeUkurController.text.trim();
    if (!RegExp(r'^\d+$').hasMatch(kode)) {
      _showDialog("Kode Ukur harus angka");
      return;
    }

    setState(() => isLoading = true);
    _resetHasil();

    try {
      final response = await http.post(
        urlAmbilUkurTemp,
        body: {'kode_ukur': kode},
      );

      final data = jsonDecode(response.body);

      // dukung 2 gaya response:
      // 1) {status:true, data:{...}}
      // 2) {error:"..."}
      if (data is Map && data.containsKey('error')) {
        _showDialog("Gagal: ${data['error']}");
        return;
      }

      if (data is Map && data['status'] == false) {
        _showDialog(data['message']?.toString() ?? "Gagal ambil data timbangan");
        return;
      }

      final payload = (data is Map && data['data'] != null) ? data['data'] : data;

      final bb = payload['berat_badan']?.toString() ?? '';
      final tb = payload['tinggi_badan']?.toString() ?? '';

      if (bb.isEmpty || tb.isEmpty) {
        _showDialog("Data timbangan tidak lengkap");
        return;
      }

      setState(() {
        beratController.text = bb;
        tinggiController.text = tb;
      });
    } catch (e) {
      _showDialog("Terjadi kesalahan saat ambil data timbangan");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _checkZScore() async {
    if (selectedPasienId == null) {
      _showDialog("Pilih pasien terlebih dahulu");
      return;
    }

    // MODE IOT
    if (inputMethod == InputMethod.iot) {
      final kode = kodeUkurController.text.trim();
      if (kode.isEmpty) {
        _showDialog("Masukkan Kode Ukur terlebih dahulu");
        return;
      }
      if (!RegExp(r'^\d+$').hasMatch(kode)) {
        _showDialog("Kode Ukur harus angka");
        return;
      }

      setState(() => isLoading = true);
      _resetHasil();

      try {
        final response = await http.post(
          urlHitungDariKode,
          body: {
            'id_pasien': selectedPasienId!,
            'kode_ukur': kode,
            // kalau mau kirim tanggal (opsional) bisa ditambah:
            // 'tanggal': '2025-12-22',
          },
        );

        final data = jsonDecode(response.body);

        if (data is Map && data.containsKey('error')) {
          _showDialog("Gagal: ${data['error']}");
          return;
        }

        if (data is Map && data['status'] == false) {
          _showDialog(data['message']?.toString() ?? "Gagal hitung Z-Score (IoT)");
          return;
        }

        final payload = (data is Map && data['data'] != null) ? data['data'] : data;

        setState(() {
          // hasil kategori
          hasilStunting = payload['kategori_tb']?.toString() ?? '';
          hasilUnderweight = payload['kategori_bb']?.toString() ?? '';

          // zscore
          zScoreBB = (payload['z_bb'] is num)
              ? (payload['z_bb'] as num).toDouble()
              : double.tryParse(payload['z_bb'].toString()) ?? 0.0;

          zScoreTB = (payload['z_tb'] is num)
              ? (payload['z_tb'] as num).toDouble()
              : double.tryParse(payload['z_tb'].toString()) ?? 0.0;

          // rumus & nilai rujuk
          rumusBB = payload['rumus_bb']?.toString();
          rumusTB = payload['rumus_tb']?.toString();
          medianBB = double.tryParse(payload['median_bb'].toString());
          sdBB = double.tryParse(payload['sd_bb'].toString());
          medianTB = double.tryParse(payload['median_tb'].toString());
          sdTB = double.tryParse(payload['sd_tb'].toString());

          // optional: update input biar sinkron dengan data timbangan yg kepakai
          if (payload['berat_badan'] != null) {
            beratController.text = payload['berat_badan'].toString();
          }
          if (payload['tinggi_badan'] != null) {
            tinggiController.text = payload['tinggi_badan'].toString();
          }
        });
      } catch (e) {
        _showDialog("Terjadi kesalahan saat menghitung Z-Score (IoT)");
      } finally {
        setState(() => isLoading = false);
      }

      return;
    }

    // MODE MANUAL (seperti kamu)
    if (tinggiController.text.isEmpty || beratController.text.isEmpty) {
      _showDialog("Lengkapi data tinggi dan berat terlebih dahulu");
      return;
    }

    final tinggi = _normalizeNumber(tinggiController.text);
    final berat = _normalizeNumber(beratController.text);

    if (!_isNumeric(tinggi) || !_isNumeric(berat)) {
      _showDialog("Tinggi/Berat harus berupa angka");
      return;
    }

    setState(() => isLoading = true);
    _resetHasil();

    try {
      final response = await http.post(
        urlHitungManual,
        body: {
          'id_pasien': selectedPasienId!,
          'tinggi_badan': tinggi,
          'berat_badan': berat,
        },
      );

      final data = jsonDecode(response.body);

      if (data.containsKey('error')) {
        _showDialog("Gagal: ${data['error']}");
        return;
      }

      setState(() {
        hasilStunting = data['kategori_tb']?.toString() ?? '';
        hasilUnderweight = data['kategori_bb']?.toString() ?? '';

        zScoreBB = (data['z_bb'] is num)
            ? (data['z_bb'] as num).toDouble()
            : double.tryParse(data['z_bb'].toString()) ?? 0.0;

        zScoreTB = (data['z_tb'] is num)
            ? (data['z_tb'] as num).toDouble()
            : double.tryParse(data['z_tb'].toString()) ?? 0.0;

        rumusBB = data['rumus_bb']?.toString();
        rumusTB = data['rumus_tb']?.toString();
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
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIot = inputMethod == InputMethod.iot;

    return Scaffold(
      appBar: AppBar(
        title: const Text('DETEKSI STUNTING'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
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

          const SizedBox(height: 16),

          // === Toggle metode input ===
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Metode Input",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<InputMethod>(
                        contentPadding: EdgeInsets.zero,
                        title: const Text("Manual"),
                        value: InputMethod.manual,
                        groupValue: inputMethod,
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            inputMethod = v;
                            kodeUkurController.clear();
                          });
                          _resetHasil();
                        },
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<InputMethod>(
                        contentPadding: EdgeInsets.zero,
                        title: const Text("Timbangan IoT"),
                        value: InputMethod.iot,
                        groupValue: inputMethod,
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            inputMethod = v;
                            // optional: kosongkan manual biar jelas dari timbangan
                            // tinggiController.clear();
                            // beratController.clear();
                          });
                          _resetHasil();
                        },
                      ),
                    ),
                  ],
                ),

                if (isIot) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: kodeUkurController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Kode Ukur",
                      border: OutlineInputBorder(),
                      hintText: "Masukkan kode dari timbangan (contoh: 1001)",
                    ),
                    onChanged: (_) => _resetHasil(),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: isLoading ? null : _ambilDataDariTimbangan,
                      icon: const Icon(Icons.sync),
                      label: const Text("Ambil dari Timbangan"),
                    ),
                  ),
                ],
              ],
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

          _hasilBox(
            title: "HASIL STUNTING",
            zLabel: "Z-Score TB",
            zValue: zScoreTB,
            kategori: hasilStunting,
          ),

          const SizedBox(height: 12),

          _hasilBox(
            title: "HASIL UNDERWEIGHT",
            zLabel: "Z-Score BB",
            zValue: zScoreBB,
            kategori: hasilUnderweight,
          ),

          const SizedBox(height: 20),

          if (rumusTB != null || rumusBB != null)
            _rumusBox(),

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
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(isIot ? "CHECK (IoT)" : "CHECK",
                      style: const TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hasilBox({
    required String title,
    required String zLabel,
    required double? zValue,
    required String kategori,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          if (zValue != null)
            Text("$zLabel: ${zValue.toStringAsFixed(2)}",
                style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 4),
          Text(kategori,
              style: const TextStyle(fontSize: 14),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _rumusBox() {
    return Container(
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

          if (rumusTB != null) ...[
            const Text("🔹 Z-Score Tinggi Badan (TB)",
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text("• Rumus: Z = (TB - Median) / SD"),
            Text("• Perhitungan: (${tinggiController.text} - $medianTB) / $sdTB"),
            if (zScoreTB != null)
              Text("• Hasil Z-Score TB: ${zScoreTB!.toStringAsFixed(2)}"),
            Text("• Kategori TB: $hasilStunting"),
            const Divider(height: 24, color: Colors.teal),
          ],

          if (rumusBB != null) ...[
            const Text("🔹 Z-Score Berat Badan (BB)",
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text("• Rumus: Z = (BB - Median) / SD"),
            Text("• Perhitungan: (${beratController.text} - $medianBB) / $sdBB"),
            if (zScoreBB != null)
              Text("• Hasil Z-Score BB: ${zScoreBB!.toStringAsFixed(2)}"),
            Text("• Kategori BB: $hasilUnderweight"),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    tinggiController.dispose();
    beratController.dispose();
    umurController.dispose();
    kodeUkurController.dispose();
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
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              onChanged: (_) => _resetHasil(),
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