import 'dart:convert';
import 'package:apmonting/deteksi_nutrisi_screen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  List nutrisi_harian = [];
  String? level;
  String? userId;

  // ===== Grafik Z-Score (WHO HFA) state =====
  Map<String, dynamic>? hfaChart;
  bool loadingChart = false;
  String? chartError;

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

  // base URL API
  final String baseApi = 'https://kithadev.my.id/monting/api';

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    tabController = TabController(length: 2, vsync: this);
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      level = prefs.getString('level');
      userId = prefs.getString('user_id');
    });

    if (level == "o" && userId != null) {
      await _fetchWaliPasien(userId!);
    } else {
      await fetchPasienList(); // normal untuk petugas
    }
  }

  Future<void> _fetchWaliPasien(String idUser) async {
    final url = Uri.parse('$baseApi/wali_pasien');
    final resp = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'id_user': idUser}),
    );

    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      if (data['status'] == 'success' && data['data'].isNotEmpty) {
        final anak = data['data'][0];
        setState(() {
          selectedPasienId = anak['pasien_id'].toString();
          selectedPasienNama = anak['nama_pasien'];
        });
        await fetchRiwayat();
      }
    }
  }

  Future<void> fetchPasienList() async {
    final url = Uri.parse('$baseApi/list_pasien');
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

    final url = Uri.parse('$baseApi/riwayat_pasien');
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
      nutrisi_harian = data['nutrisi_total'];
    });

    // Ambil dataset grafik WHO HFA berbasiskan pasien_id
    await _fetchHfaChart();
  }

  Future<void> _fetchHfaChart() async {
    if (selectedPasienId == null) return;
    setState(() {
      loadingChart = true;
      chartError = null;
    });
    try {
      final url = Uri.parse('$baseApi/hfa_chart_by_pasien');
      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_pasien': int.parse(selectedPasienId!)}),
      );
      if (resp.statusCode == 200) {
        final obj = jsonDecode(resp.body);
        if (obj is Map && obj['status'] == 'ok') {
          setState(() {
            hfaChart = (obj as Map).cast<String, dynamic>();
            loadingChart = false;
          });
        } else {
          setState(() {
            chartError = 'Format respons tidak sesuai';
            loadingChart = false;
          });
        }
      } else {
        setState(() {
          chartError = 'HTTP ${resp.statusCode}: ${resp.body}';
          loadingChart = false;
        });
      }
    } catch (e) {
      setState(() {
        chartError = e.toString();
        loadingChart = false;
      });
    }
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
                            .where((e) => (e['nama'] ?? '')
                                .toString()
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
                          onTap: () async {
                            setState(() {
                              selectedPasienId = item['pasien_id'].toString();
                              selectedPasienNama = item['nama'];
                            });
                            Navigator.pop(context);
                            await fetchRiwayat(); // ini sekalian memuat grafik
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
    return Scaffold(
      appBar: AppBar(
        title: const Text("Rekam Medis"),
        backgroundColor: const Color(0xFF93F6F1),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Header pasien + tanggal
          Container(
            color: const Color(0xFF93F6F1),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.person),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("NAMA", style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(selectedPasienNama ?? (level == "o" ? "-" : "Pilih pasien")),
                    ],
                  ),
                ),
                if (level != "o") // sembunyikan tombol pilih pasien kalau ortu
                  IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: showPasienPopup,
                  ),
                IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2050),
                      initialDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() => selectedTanggal = date.toString().split(" ")[0]);
                      await fetchRiwayat();
                    }
                  },
                )
              ],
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
              physics: const NeverScrollableScrollPhysics(),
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

  // ====================== Z-SCORE TAB (dengan grafik) ======================
  Widget buildZscoreTab() {
    String formatTanggal(String rawDate) {
      try {
        final parsed = DateTime.parse(rawDate);
        return DateFormat('dd-MM-yyyy').format(parsed);
      } catch (e) {
        return rawDate;
      }
    }

    final kategori = kategoriGiziZscore;
    final filtered = zscoreList.where((e) {
      if (selectedKategori == "Semua") return true;
      return e['kategori_bb'] == selectedKategori || e['kategori_tb'] == selectedKategori;
    }).toList();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // ===== Filter kategori =====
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

        // ====== Panel Grafik WHO HFA ======
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(
            children: [
              const Text("Grafik WHO (TB/U)", style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              IconButton(
                tooltip: 'Refresh grafik',
                onPressed: _fetchHfaChart,
                icon: const Icon(Icons.refresh),
              )
            ],
          ),
        ),
        SizedBox(
          height: 300,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: _buildHfaChartWidget(),
          ),
        ),

        const Divider(),

        // ====== Daftar Riwayat Z-Score ======
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: Text("Tidak ada data z-score")),
          )
        else
          ...filtered.map((item) {
            return Card(
              elevation: 4,
              shadowColor: Colors.teal.withOpacity(0.3),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tanggal + Icon
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 18, color: Colors.teal),
                        const SizedBox(width: 6),
                        Text(
                          formatTanggal(item['created_at'].toString().split(' ')[0]),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16),

                    // Berat badan & tinggi badan
                    Row(
                      children: [
                        const Icon(Icons.monitor_weight, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text("BB: ${item['berat_badan']} kg"),
                        const SizedBox(width: 20),
                        const Icon(Icons.height, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text("TB: ${item['tinggi_badan']} cm"),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Z-score BB
                    Row(
                      children: [
                        const Icon(Icons.fitness_center, color: Colors.pink),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Z-BB: ${item['z_bb']} (${item['kategori_bb']})",
                            style: TextStyle(
                              color: item['kategori_bb'] == "Obesitas"
                                  ? Colors.red
                                  : Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Z-score TB
                    Row(
                      children: [
                        const Icon(Icons.accessibility_new, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Z-TB: ${item['z_tb']} (${item['kategori_tb']})",
                            style: const TextStyle(color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
      ],
    );
  }

  Widget buildZscoreTab2() {
    final kategori = kategoriGiziZscore;
    final filtered = zscoreList.where((e) {
      if (selectedKategori == "Semua") return true;
      return e['kategori_bb'] == selectedKategori || e['kategori_tb'] == selectedKategori;
    }).toList();

    return Column(
      children: [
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
        // ====== Panel Grafik WHO HFA ======
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(
            children: [
              const Text("Grafik WHO (TB/U)", style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              IconButton(
                tooltip: 'Refresh grafik',
                onPressed: _fetchHfaChart,
                icon: const Icon(Icons.refresh),
              )
            ],
          ),
        ),
        SizedBox(
          height: 300,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: _buildHfaChartWidget(),
          ),
        ),

        const Divider(),

        // ====== Daftar Riwayat Z-Score ======
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text("Tidak ada data z-score"))
              : ListView.builder(
                  itemCount: filtered.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return Card(
                      child: ListTile(
                        title: Text("Tanggal: ${item['created_at'].toString().split(' ')[0]}"),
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
                ),
        ),
      ],
    );
  }

  Widget _buildHfaChartWidget() {
    if (selectedPasienId == null) {
      return const Center(child: Text("Pilih pasien terlebih dahulu"));
    }
    if (loadingChart) {
      return const Center(child: CircularProgressIndicator());
    }
    if (chartError != null) {
      return Center(
        child: Text("Gagal memuat grafik: $chartError", textAlign: TextAlign.center),
      );
    }
    if (hfaChart == null || hfaChart!['status'] != 'ok') {
      return const Center(child: Text("Grafik tidak tersedia"));
    }

    final domain = hfaChart!['domain'] as Map<String, dynamic>;
    final linesJson = (hfaChart!['lines'] as List);
    final childPoint = hfaChart!['child_point']; // {x,y} atau null
    final zTb = hfaChart!['z_tb'];
    final kategoriTb = hfaChart!['kategori_tb'];
    final usiaBulan = hfaChart!['usia_bulan'];

    // konversi garis
    final List<LineChartBarData> lineBars = [];
    Color colorForZ(num z) {
      if (z == 0) return Colors.green; // 0 SD
      if (z == -2 || z == 2) return Colors.pink; // ±2 SD
      return Colors.grey; // ±3 SD
    }
    for (final l in linesJson) {
      final z = l['z'] as num;
      final pts = (l['points'] as List)
          .map((p) => FlSpot((p['x'] as num).toDouble(), (p['y'] as num).toDouble()))
          .toList();
      lineBars.add(LineChartBarData(
        spots: pts,
        isCurved: false,
        barWidth: 2,
        color: colorForZ(z),
        dotData: const FlDotData(show: false),
      ));
    }

    // titik anak
    if (childPoint != null) {
      final cx = (childPoint['x'] as num).toDouble();
      final cy = (childPoint['y'] as num).toDouble();

      // ambil nilai Z-score TB
      final double zValue = (zTb is num)
          ? zTb.toDouble()
          : double.tryParse(zTb.toString()) ?? 0;

      // warna titik sesuai z-score
      Color dotColor;
      if (zValue < -2) {
        dotColor = Colors.red;
      } else if (zValue > 2) {
        dotColor = Colors.orange;
      } else {
        dotColor = Colors.green;
      }

      lineBars.add(
        LineChartBarData(
          spots: [FlSpot(cx, cy)],
          isCurved: false,
          barWidth: 0,
          color: Colors.transparent,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              return FlDotCirclePainter(
                radius: 5,
                color: dotColor,
                strokeWidth: 2,
                strokeColor: Colors.white,
              );
            },
          ),
        ),
      );
    }

    final double minX = (domain['minX'] as num).toDouble();
    final double maxX = (domain['maxX'] as num).toDouble();
    final double minY = (domain['minY'] as num).toDouble();
    final double maxY = (domain['maxY'] as num).toDouble();

    String monthToLabel(double m) {
      final mi = m.round();
      if (mi % 6 == 0) {
        final years = mi ~/ 12;
        final rem = mi % 12;
        if (rem == 0) return "${years}y";
        if (rem == 6) return "${years}.5y";
      }
      return "";
    }

    return Column(
      children: [
        Expanded(
          child: LineChart(
            LineChartData(
              minX: minX, maxX: maxX, minY: minY, maxY: maxY,
              gridData: const FlGridData(show: true),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(
                  axisNameWidget: Text("Tinggi (cm)"),
                  axisNameSize: 18,
                  sideTitles: SideTitles(showTitles: true, reservedSize: 38),
                ),
                bottomTitles: AxisTitles(
                  axisNameWidget: const Text("Usia (bulan)"),
                  axisNameSize: 18,
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 6,
                    getTitlesWidget: (v, meta) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(monthToLabel(v), style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                ),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              lineBarsData: lineBars,
              borderData: FlBorderData(show: true),
            ),
          ),
        ),
        // legend + ringkasan
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: const [
              _LegendDot(color: Colors.grey, label: "-3 SD"),
              _LegendDot(color: Colors.pink, label: "-2 SD"),
              _LegendDot(color: Colors.green, label: "0 SD"),
              _LegendDot(color: Colors.pink, label: "+2 SD"),
              _LegendDot(color: Colors.grey, label: "+3 SD"),
            ],
          ),
        ),
        if (childPoint != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              "Usia: ${usiaBulan} bln • Tinggi: ${(childPoint['y'] as num).toDouble().toStringAsFixed(1)} cm • Z TB/U: ${zTb ?? '-'} • ${kategoriTb ?? '-'}",
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }

  // ====================== NUTRISI TAB ======================
  Widget buildNutrisiTab() {
    final data = nutrisi_harian;

    String formatTanggal(String rawDate) {
      try {
        final parsed = DateTime.parse(rawDate);
        return DateFormat('dd-MM-yyyy').format(parsed);
      } catch (e) {
        return rawDate;
      }
    }

    return Column(
      children: [
        if (level == "o")
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => DeteksiNutrisiPage()),
                      );
                    },
                    icon: const Icon(Icons.food_bank, color: Colors.white),
                    label: const Text(
                      "Tambah Data Nutrisi",
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        data.isEmpty
            ? const Center(child: Padding(
                padding: EdgeInsets.only(top: 24),
                child: Text("Tidak ada data nutrisi"),
              ))
            : Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: data.length,
                  itemBuilder: (context, index) {
                    final item = data[index];

                    // Decode keterangan jadi List<Map>
                    final List<dynamic> keteranganList =
                        jsonDecode(item['keterangan'] ?? '[]');

                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ExpansionTile(
                        leading: const Icon(Icons.date_range, color: Colors.teal),
                        title: Text(
                          "Tanggal: ${formatTanggal(item['tanggal'])}",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          "Total Energi: ${item['total_energi_kal']} kkal",
                          style: const TextStyle(color: Colors.grey),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              children: keteranganList.map((ket) {
                                return Card(
                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                  color: Colors.teal.shade50,
                                  child: ListTile(
                                    leading: const Icon(Icons.food_bank, color: Colors.teal),
                                    title: Text(
                                      ket['nutrisi'],
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text(
                                      "Aktual: ${ket['total_aktual']} | "
                                      "Rujukan: ${ket['nilai_rujukan']}\n"
                                      "Selisih: ${ket['selisih']} → ${ket['status']}",
                                    ),
                                    trailing: Icon(
                                      ket['status'] == "Kurang"
                                          ? Icons.arrow_downward
                                          : Icons.arrow_upward,
                                      color: ket['status'] == "Kurang"
                                          ? Colors.red
                                          : Colors.green,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          )
                        ],
                      ),
                    );
                  },
                ),
              ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 14, height: 3, color: color),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
