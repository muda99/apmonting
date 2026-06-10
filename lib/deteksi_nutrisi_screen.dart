import 'dart:convert';
import 'package:apmonting/search_pasien_bottom_sheet.dart';
import 'package:apmonting/tambah_nutrisi_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeteksiNutrisiPage extends StatefulWidget {
  const DeteksiNutrisiPage({super.key});

  @override
  State<DeteksiNutrisiPage> createState() => _DeteksiNutrisiPageState();
}

class _DeteksiNutrisiPageState extends State<DeteksiNutrisiPage> {
  String? selectedPasienId;
  String? selectedNama;
  DateTime selectedDate = DateTime.now();
  List nutrisiList = [];
  String hasil = '';
  bool isLoading = false;
 

    String? userLevel;
  String? userId;

  @override
  void initState() {
    super.initState();
    _initUser();
  }

  Future<void> _initUser() async {
    final prefs = await SharedPreferences.getInstance();
    userLevel = prefs.getString('level');
    userId = prefs.getString('user_id');

    if (userLevel == "o" && userId != null) {
      await fetchWaliPasien(userId!);
    }
  }

  Future<void> fetchWaliPasien(String idUser) async {
    final url = Uri.parse("https://kithadev.my.id/monting/api/wali_pasien");
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"id_user": idUser}),
    );

    final data = jsonDecode(response.body);
    if (data['status'] == 'success' && data['data'].isNotEmpty) {
      final anak = data['data'][0];
      setState(() {
        selectedPasienId = anak['pasien_id'].toString();
        selectedNama = anak['nama_pasien'];
      });
      fetchNutrisiList();
    }
  }

  Future<void> fetchPasienList(String keyword) async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/list_pasien');
    var request = http.MultipartRequest('POST', url);
    request.fields['nama'] = keyword;

    final response = await request.send();
    final res = await http.Response.fromStream(response);
    final data = jsonDecode(res.body);

    if (data['status'] == 'success') {
      List pasien = data['data'];
      showModalBottomSheet(
        context: context,
        builder: (_) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Cari nama pasien',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) {
                    fetchPasienList(value);
                  },
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: pasien.length,
                  itemBuilder: (context, index) {
                    final p = pasien[index];
                    return ListTile(
                      title: Text(p['nama']),
                      subtitle: Text(p['alamat']),
                      onTap: () {
                        setState(() {
                          selectedNama = p['nama'];
                          selectedPasienId = p['pasien_id'];
                        });
                        Navigator.pop(context);
                        fetchNutrisiList();
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
    }
  }
    Future<void> _showPasienPopup() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SearchPasienBottomSheet(
        onSelected: (pasien) {
          setState(() {
            selectedPasienId = pasien['pasien_id'];
            selectedNama = pasien['nama'];

          });
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> fetchNutrisiList() async {
    if (selectedPasienId == null) return;

    final url = Uri.parse('https://kithadev.my.id/monting/api/list_nutrisi_detail');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'id_pasien': selectedPasienId!,
        'tanggal': DateFormat('yyyy-MM-dd').format(selectedDate),
      },
    );

    final data = jsonDecode(response.body);
    if (data['status'] == 'success') {
      setState(() {
        nutrisiList = data['data'];
      });
    }
  }

  // Future<void> hitungTotalNutrisi() async {
  //   if (selectedPasienId == null) return;
  //   setState(() => isLoading = true);

  //   final url = Uri.parse('https://kithadev.my.id/monting/api/hitung_total_nutrisi');
  //   final response = await http.post(
  //     url,
  //     headers: {'Content-Type': 'application/json'},
  //     body: jsonEncode({
  //       'id_pasien': selectedPasienId!,
  //       'tanggal': DateFormat('yyyy-MM-dd').format(selectedDate),
  //     }),
  //   );

  //   final data = jsonDecode(response.body);
  //   setState(() {
  //     final totalKonsumsi = data['total_konsumsi'] ?? {};
  //         hasil = 'Energi: ${totalKonsumsi['total_energi_kal'] ?? '-'}, ''Protein: ${totalKonsumsi['total_protein'] ?? '-'}';

  //     isLoading = false;
  //   });
  // }

  Map<String, dynamic>? hasilData;


Future<void> hitungTotalNutrisi() async {
  if (selectedPasienId == null) return;
  setState(() => isLoading = true);

  final url = Uri.parse('https://kithadev.my.id/monting/api/hitung_total_nutrisi_v2');
  final response = await http.post(
    url,
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'id_pasien': selectedPasienId!,
      'tanggal': DateFormat('yyyy-MM-dd').format(selectedDate),
    }),
  );

  setState(() {
    hasilData = jsonDecode(response.body);
    isLoading = false;
  });
}


  void _openInputDetail() async {
    if (selectedPasienId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih pasien terlebih dahulu.')),
      );
      return;
    }

    final success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InputNutrisiDetailPage(
          idPasien: selectedPasienId!,
          tanggal: DateFormat('yyyy-MM-dd').format(selectedDate),
        ),
      ),
    );

    if (success == true) {
      fetchNutrisiList();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DETEKSI NUTRISI')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Center(child: Image.asset('assets/images/logo.png', height: 100)),
            const SizedBox(height: 10),
            Center(
              child: InkWell(
                onTap: userLevel == "o" ? null : () => _showPasienPopup(),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(selectedNama ?? "NAMA",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    if (userLevel != "o") const Icon(Icons.keyboard_arrow_down),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Row(
            //   children: [
            //     const Text("tanggal input gizi :"),
            //     const SizedBox(width: 12),
            //     Expanded(
            //       child: InkWell(
            //         onTap: () async {
            //           DateTime? picked = await showDatePicker(
            //             context: context,
            //             initialDate: selectedDate,
            //             firstDate: DateTime(2020),
            //             lastDate: DateTime(2030),
            //           );
            //           if (picked != null) {
            //             setState(() => selectedDate = picked);
            //             fetchNutrisiList();
            //           }
            //         },
            //         child: InputDecorator(
            //           decoration: const InputDecoration(border: OutlineInputBorder()),
            //           child: Text(DateFormat('dd-MM-yyyy').format(selectedDate)),
            //         ),
            //       ),
            //     ),
            //   ],
            // ),
            Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 16),
                    const Text("tanggal input gizi :", style: TextStyle(fontSize: 14)),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                          fetchNutrisiList();
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(DateFormat('dd-MM-yyyy').format(selectedDate)),
                      ),
                    ),
                  ],
                ),

            const SizedBox(height: 12),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text("NO"), Text("MAKANAN"), Text("KALORI TOTAL")],
            ),
            const SizedBox(height: 6),
            Table(
              border: TableBorder.all(),
              columnWidths: const {
                0: FixedColumnWidth(40),
                1: FlexColumnWidth(),
                2: FixedColumnWidth(100),
              },
              children: nutrisiList.isEmpty
                  ? List.generate(3, (index) => TableRow(
                      children: List.generate(3, (_) => Container(
                            height: 40,
                            alignment: Alignment.center,
                            child: const Text(''),
                          )),
                    ))
                  : nutrisiList.asMap().entries.map((entry) {
                      final i = entry.key;
                      final item = entry.value;
                      return TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(6),
                            child: Text("${i + 1}", textAlign: TextAlign.center),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(6),
                            child: Text(item['nama_nutrisi']),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(6),
                            child: Text(item['energi_total_harian']),
                          ),
                        ],
                      );
                    }).toList(),
            ),

            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: _openInputDetail,
                child: const Text("TAMBAH"),
              ),
            ),
            const SizedBox(height: 12),
            // Container(
            //   padding: const EdgeInsets.all(12),
            //   height: 100,
            //   decoration: BoxDecoration(
            //     border: Border.all(color: Colors.black),
            //   ),
            //   child: Text("HASIL\n$hasil", textAlign: TextAlign.center),
            // ),
            hasilData == null
    ? Container(
        padding: const EdgeInsets.all(12),
        height: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: Colors.black)),
        child: const Text("HASIL AKAN MUNCUL DI SINI", textAlign: TextAlign.center),
      )
    : Container(
      padding: const EdgeInsets.all(12),
       
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: Colors.black)),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Center(
            //   child: Card(
            //     color: Colors.blue.shade50,
            //     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            //     child: Padding(
            //       padding: const EdgeInsets.all(12),
            //       child: Wrap(
            //         spacing: 8,
            //         runSpacing: 6,
            //         children: (hasilData!['total_konsumsi'] as Map<String, dynamic>)
            //             .entries
            //             .map((e) => Chip(
            //                   label: Text("${e.key}: ${e.value}"),
            //                   backgroundColor: Colors.white,
            //                 ))
            //             .toList(),
            //       ),
            //     ),
            //   ),
            // ),
            const SizedBox(height: 10),
            const Text("Detail Perhitungan",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            ...(hasilData!['perhitungan'] as List).map((item) {
              final status = (item['status'] ?? '').toString().toLowerCase();
              Color warna;
              IconData icon;
              if (status.contains('kurang')) {
                warna = Colors.red.shade100;
                icon = Icons.arrow_downward;
              } else if (status.contains('lebih')) {
                warna = Colors.orange.shade100;
                icon = Icons.arrow_upward;
              } else {
                warna = Colors.green.shade100;
                icon = Icons.check;
              }
      
              return Card(
                color: warna,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: Icon(icon, color: Colors.black87),
                  title: Text(item['nutrisi'] ?? ''),
                  subtitle: Text(
                    "Aktual: ${item['total_aktual']}, Rujukan: ${item['nilai_rujukan']}\n"
                    "Selisih: ${item['selisih']}, Rumus: ${item['rumus']}",
                  ),
                  trailing: Text(item['status'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              );
            }).toList(),
          ],
        ),
    ),

            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: isLoading ? null : hitungTotalNutrisi,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("CHECK"),
            ),
          ],
        ),
      ),
    );
  }
}
