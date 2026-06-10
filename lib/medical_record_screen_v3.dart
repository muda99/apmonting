import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class MedicalRecordScreen extends StatefulWidget {
  const MedicalRecordScreen({super.key});

  @override
  State<MedicalRecordScreen> createState() => _MedicalRecordScreenState();
}

class _MedicalRecordScreenState extends State<MedicalRecordScreen>
    with TickerProviderStateMixin {
  List pasienList = [];
  String? selectedPasienId;
  String? selectedPasienNama;

  List zscoreList = [];
  List nutrisiList = [];

  String selectedKategori = 'Semua';
  String selectedTanggal = '';
  TabController? tabController;

  final kategoriGiziZscore = [
    'Semua',
    'Gizi Buruk',
    'Gizi Kurang',
    'Gizi Normal',
    'Gizi Lebih',
    'Obesitas',
    'Sangat Pendek',
    'Pendek',
    'Normal',
    'Tinggi',
    'Sangat Tinggi',
  ];

  @override
  void initState() {
    super.initState();
    fetchPasienList();
    tabController = TabController(length: 2, vsync: this);
  }

  Future<void> fetchPasienList() async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/list_pasien');
    final request = http.MultipartRequest('POST', url);
    request.fields['nama'] = '';
    final response = await request.send();
    final res = await http.Response.fromStream(response);
    final data = jsonDecode(res.body);
    setState(() {
      pasienList = data['data'];
    });
  }

  Future<void> fetchRiwayat() async {
    if (selectedPasienId == null) return;

    final url = Uri.parse('https://kithadev.my.id/monting/api/riwayat_pasien');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'id_pasien': selectedPasienId!,
        'tanggal': selectedTanggal,
      },
    );

    final data = jsonDecode(response.body);
    setState(() {
      zscoreList = data['zscore'];
      nutrisiList = data['nutrisi_harian'];
    });
  }


void showPasienPopup() {
  showDialog(
    context: context,
    builder: (_) {
      TextEditingController cariController = TextEditingController();
      List filtered = List.from(pasienList);

      return StatefulBuilder(builder: (context, setStateDialog) {
        return AlertDialog(
          title: const Text("Pilih Pasien"),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: cariController,
                  decoration: const InputDecoration(
                    hintText: "Cari nama...",
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setStateDialog(() {
                      filtered = pasienList
                          .where((e) => e['nama']
                              .toLowerCase()
                              .contains(value.toLowerCase()))
                          .toList();
                    });
                  },
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final String tanggalLahir = item['tanggal_lahir'] ?? '';
                      final String formattedTanggal = tanggalLahir.isNotEmpty
                          ? '${tanggalLahir.substring(8, 10)}-${tanggalLahir.substring(5, 7)}-${tanggalLahir.substring(0, 4)}'
                          : '-';

                      return ListTile(
                        title: Text(item['nama']),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tgl Lahir: $formattedTanggal'),
                            Text('Ortu: ${item['nama_ortu'] ?? '-'}'),
                          ],
                        ),
                        onTap: () {
                          setState(() {
                            selectedPasienId = item['pasien_id'];
                            selectedPasienNama = item['nama'];
                          });
                          fetchRiwayat();
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Tutup"),
            )
          ],
        );
      });
    },
  );
}




  @override
  Widget build(BuildContext context) {
    final kategori = kategoriGiziZscore;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Rekam Medis"),
        backgroundColor: const Color(0xFF93F6F1),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFF93F6F1),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.person),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: showPasienPopup,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("NAMA", style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(selectedPasienNama ?? "Pilih pasien"),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2026),
                      initialDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() => selectedTanggal = date.toString().split(" ")[0]);
                      fetchRiwayat();
                    }
                  },
                )
              ],
            ),
          ),

          // Filter kategori gizi
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: kategori.map((kat) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(kat),
                      selected: selectedKategori == kat,
                      onSelected: (_) {
                        setState(() => selectedKategori = kat);
                      },
                      selectedColor: Colors.teal.shade100,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Tabs
          TabBar(
            controller: tabController,
            tabs: const [
              Tab(text: "Z-Score"),
              Tab(text: "Nutrisi"),
            ],
            labelColor: Colors.teal,
            indicatorColor: Colors.teal,
          ),

          Expanded(
            child: TabBarView(
              controller: tabController,
              children: [
                buildZscoreTab(),
                buildNutrisiTab(),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget buildZscoreTab() {
    final filtered = zscoreList.where((e) {
      if (selectedKategori == "Semua") return true;
      return e['kategori_bb'] == selectedKategori || e['kategori_tb'] == selectedKategori;
    }).toList();

    if (filtered.isEmpty) {
      return const Center(child: Text("Tidak ada data z-score"));
    }

    return ListView.builder(
      itemCount: filtered.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final item = filtered[index];
        return Card(
          child: ListTile(
            title: Text("Tanggal: ${item['created_at'].split(' ')[0]}"),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("BB: ${item['berat_badan']} kg, TB: ${item['tinggi_badan']} cm"),
                Text("Z-BB: ${item['z_bb']} (${item['kategori_bb']})"),
                Text("Z-TB: ${item['z_tb']} (${item['kategori_tb']})"),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildNutrisiTab() {
    final data = nutrisiList;

    if (data.isEmpty) {
      return const Center(child: Text("Tidak ada data nutrisi"));
    }

    return ListView.builder(
      itemCount: data.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final item = data[index];
        final detail = item['detail_makanan'] as List;

        return Card(
          child: ListTile(
            title: Text("Tanggal: ${item['tanggal']}"),
            subtitle: Text("Total Kalori: ${item['total_kalori']} - Energi: ${item['total_energi']}"),
            // children: detail.map((d) {
            //   return ListTile(
            //     title: Text("${d['nama_nutrisi']} (${d['porsi']} ${d['satuan']})"),
            //     subtitle: Text("Kalori: ${d['kalori_total']} - Energi: ${d['energi_total']}"),
            //   );
            // }).toList(),
          ),
        );
      },
    );
  }
}
