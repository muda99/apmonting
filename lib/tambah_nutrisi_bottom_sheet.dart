import 'dart:convert';
import 'package:apmonting/tambah_recall_data.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart'; 

class InputNutrisiDetailPage extends StatefulWidget {
  final String idPasien;
  final String tanggal;

  const InputNutrisiDetailPage({
    super.key,
    required this.idPasien,
    required this.tanggal,
  });

  @override
  State<InputNutrisiDetailPage> createState() => _InputNutrisiDetailPageState();
}

class _InputNutrisiDetailPageState extends State<InputNutrisiDetailPage> {
  List nutrisiList = [];
  String? selectedNutrisiId;
  String? selectedNamaNutrisi; 
  String? akses;
  TextEditingController searchController = TextEditingController();
  List filteredNutrisiList = [];


  double energi = 0;
  double kalori = 0;
  int porsi = 1;
  bool isLoading = false;

  final porsiController = TextEditingController();
  final energiController = TextEditingController();
  final kaloriController = TextEditingController();
     Future<void> _loadAkses() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      akses = prefs.getString('level');
    });
  }

  @override
  void initState() {
    super.initState();
    _loadAkses();
    fetchNutrisiOptions();
  }

  Future<void> fetchNutrisiOptions() async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/list_nutrisi');
    var request = http.MultipartRequest('POST', url);
    request.fields['cari'] = "";
    final response = await request.send();
    final res = await http.Response.fromStream(response);
    final data = jsonDecode(res.body);
    if (data['data'] != null) {
      setState(() => nutrisiList = data['data']);
    }
  }

  void hitungKaloriLokal() {
    if (selectedNutrisiId == null || porsi == 0) return;

    final selected = nutrisiList.firstWhere((n) => n['nutrisi_id'] == selectedNutrisiId);
    final double energiPerPorsi = double.parse(selected['energi']);
    final double kaloriPerPorsi = double.parse(selected['kalori']);

    setState(() {
      energi = energiPerPorsi * porsi;
      kalori = kaloriPerPorsi * porsi;
      energiController.text = energi.toStringAsFixed(2);
      kaloriController.text = kalori.toStringAsFixed(2);
    });
  }

  Future<void> simpan() async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/input_detail_nutrisi_v2');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "id_pasien": widget.idPasien,
        "id_nutrisi": selectedNutrisiId,
        "porsi": porsi,
        "tanggal": widget.tanggal,
      }),
    );

    final data = jsonDecode(response.body);
    if (data['status'] == "Detail nutrisi disimpan") {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal menyimpan")),
      );
    }
  }
void _showSearchableNutrisiDialog(BuildContext context) {
  filteredNutrisiList = nutrisiList;

  showDialog(
    context: context,
    builder: (_) {
      return StatefulBuilder(builder: (context, setStateDialog) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text("Pilih Jenis Makanan"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: searchController,
                decoration: const InputDecoration(
                  hintText: "Cari makanan...",
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  setStateDialog(() {
                    filteredNutrisiList = nutrisiList.where((item) {
                      final nama = item['nama_nutrisi'].toLowerCase();
                      return nama.contains(value.toLowerCase());
                    }).toList();
                  });
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 300,
                width: double.maxFinite,
                child: ListView.builder(
                  itemCount: filteredNutrisiList.length,
                  itemBuilder: (context, index) {
                    final item = filteredNutrisiList[index];
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        onTap: () {
                          setState(() {
                            selectedNutrisiId = item['nutrisi_id'];
                            selectedNamaNutrisi = item['nama_nutrisi'];
                          });
                          Navigator.pop(context);
                        },
                        title: Text(
                          item['nama_nutrisi'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Satuan: ${item['satuan']}", style: const TextStyle(height: 1.4)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          actions: [
        if(akses!='o')
            ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text("Tambah Jenis Makanan"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7CF6F0),
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                Navigator.pop(context); // tutup dialog dulu
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const InputJenisMakananPage()),
                );
                if (result == true) {
                  // refresh list nutrisi
                  await fetchNutrisiOptions();
                  setState(() {
                    filteredNutrisiList = nutrisiList;
                  });
                }
              },
            ),
                TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Tutup"),
            ),
          ],
        );
      });
    },
  );
}





  void clearAll() {
    porsiController.clear();
    energiController.clear();
    kaloriController.clear();
    setState(() {
      porsi = 1;
      energi = 0;
      kalori = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("INPUT DATA RECALL")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const Text("Tanggal", style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            InputDecorator(
              decoration: const InputDecoration(
                filled: true,
                fillColor: Color(0xFFD9D9D9),
                suffixIcon: Icon(Icons.calendar_today),
                border: OutlineInputBorder(),
              ),
              child: Text(widget.tanggal),
            ),
            const SizedBox(height: 16),

InkWell(
  onTap: () => _showSearchableNutrisiDialog(context),
  child: InputDecorator(
    decoration: const InputDecoration(
      labelText: "JENIS MAKANAN",
      border: OutlineInputBorder(),
    ),
    child: Text(
      selectedNamaNutrisi ?? 'Pilih makanan',
      style: const TextStyle(fontSize: 16),
    ),
  ),
),


            const SizedBox(height: 12),

            TextFormField(
              controller: porsiController,
              decoration: InputDecoration(
                labelText: "PORSI",
                 border: OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => porsiController.clear()),
                ),
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) => setState(() => porsi = int.tryParse(value) ?? 1),
            ),
            const SizedBox(height: 12),

            // TextFormField(
            //   controller: energiController,
            //   decoration: InputDecoration(
            //     labelText: "ENERGI (KKAL PER GRAM)",
            //      border: OutlineInputBorder(),
            //     suffixIcon: IconButton(
            //       icon: const Icon(Icons.close),
            //       onPressed: () => energiController.clear(),
            //     ),
            //   ),
            //   readOnly: true,
            // ),
            // const SizedBox(height: 12),

            // TextFormField(
            //   controller: kaloriController,
            //   decoration: InputDecoration(
            //     labelText: "KALORI TOTAL",
            //      border: OutlineInputBorder(),
            //     suffixIcon: IconButton(
            //       icon: const Icon(Icons.close),
            //       onPressed: () => kaloriController.clear(),
            //     ),
            //   ),
            //   readOnly: true,
            // ),
            // const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: simpan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7CF6F0), // warna cyan terang
                    ),
                    child: const Text("SIMPAN", style: TextStyle(color: Colors.black)),
                  ),
                ),
    //             const SizedBox(width: 16),
    //             Expanded(
    //               child: ElevatedButton(
    //                 onPressed: hitungKaloriLokal,
    //                 style: ElevatedButton.styleFrom(
    //                   backgroundColor: const Color(0xFF00695C), // warna hijau tua
    //                    foregroundColor: Colors.white,            // warna teks
    // overlayColor: Colors.teal.shade700,       
    //                 ),
    //                 child: const Text("CHECK"),
    //               ),
    //             ),
              ],
            ),
            // const SizedBox(height: 16),

            // OutlinedButton(
            //   onPressed: () => Navigator.pop(context),
            //   style: OutlinedButton.styleFrom(
            //     side: const BorderSide(color: Colors.black),
            //   ),
            //   child: const Text("Kembali", style: TextStyle(color: Colors.black)),
            // ),
          ],
        ),
      ),
    );
  }
}
