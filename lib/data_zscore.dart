import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';

class DataZScore extends StatefulWidget {
  const DataZScore({super.key});

  @override
  State<DataZScore> createState() => _DataZScoreState();
}

class _DataZScoreState extends State<DataZScore> {
  bool loading = true;
  Map<String, dynamic>? data;

  // Filter
  DateTimeRange? selectedDateRange;
  String? selectedProvinsi;
  String? selectedKabupaten;
  String? selectedKecamatan;
  String? selectedDesa;

  // List data wilayah
  List provinsiList = [];
  List kabupatenList = [];
  List kecamatanList = [];
  List desaList = [];

  // Ganti sesuai server kamu
  String baseUrl = "https://kithadev.my.id/monting/api";

  @override
  void initState() {
    super.initState();
    getProvinsi();
    fetchData();
  }

  // ===================== Helper Tanggal =====================
  String formatDisplayDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}"
        "-${date.month.toString().padLeft(2, '0')}"
        "-${date.year}";
  }

  String formatApiDate(DateTime date) {
    return "${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}";
  }

  // ===================== API WILAYAH =====================
  Future<void> getProvinsi() async {
    final res = await http.get(Uri.parse("$baseUrl/get_provinsi"));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      setState(() {
        provinsiList = body['data'];
      });
    }
  }

  Future<void> getKabupaten(String provinsiId) async {
    final res = await http.post(Uri.parse("$baseUrl/get_kota"), body: {
      "id_provinsi": provinsiId,
    });
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      setState(() {
        kabupatenList = body['data'];
        kecamatanList = [];
        desaList = [];
        selectedKabupaten = null;
        selectedKecamatan = null;
        selectedDesa = null;
      });
    }
  }

  Future<void> getKecamatan(String kabupatenId) async {
    final res =
        await http.post(Uri.parse("$baseUrl/get_kecamatan"), body: {
      "id_kota": kabupatenId,
    });
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      setState(() {
        kecamatanList = body['data'];
        desaList = [];
        selectedKecamatan = null;
        selectedDesa = null;
      });
    }
  }

  Future<void> getDesa(String kecamatanId) async {
    final res = await http.post(Uri.parse("$baseUrl/get_desa"), body: {
      "id_kecamatan": kecamatanId,
    });
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      setState(() {
        desaList = body['data'];
        selectedDesa = null;
      });
    }
  }

  // ===================== FETCH DATA Z-SCORE =====================
  Future<void> fetchData() async {
    setState(() => loading = true);

    final url = Uri.parse("$baseUrl/laporan_zscore_list");
    final body = {
      "id_provinsi": selectedProvinsi,
      "id_kabupaten": selectedKabupaten,
      "id_kecamatan": selectedKecamatan,
      "desa_id": selectedDesa,
      "tanggal_mulai": selectedDateRange != null
          ? formatApiDate(selectedDateRange!.start)
          : null,
      "tanggal_selesai": selectedDateRange != null
          ? formatApiDate(selectedDateRange!.end)
          : null,
    };

    final res = await http.post(url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body));

    if (!mounted) return;
    if (res.statusCode == 200) {
      setState(() {
        data = jsonDecode(res.body) as Map<String, dynamic>;
        loading = false;
      });
    } else {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat data (${res.statusCode})'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ===================== Cast Map rekap -> Map<String,int> =====================
  Map<String, int> _toStringIntMap(dynamic raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0));
    }
    return {};
  }

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    final rekapBB = _toStringIntMap(data?['rekapitulasi_bb']);
    final rekapTB = _toStringIntMap(data?['rekapitulasi_tb']);
    final listPasien = (data?['list_pasien'] is List)
        ? List<Map<String, dynamic>>.from(data!['list_pasien'])
        : <Map<String, dynamic>>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Laporan Z-Score Anak"),
        backgroundColor: Colors.teal,
        actions: [
          if (data != null && listPasien.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: () => _exportToExcel(context, rekapBB, rekapTB, listPasien),
              tooltip: 'Export Excel',
            ),
        ],
      ),
      body: Column(
        children: [
          // === FILTER SECTION ===
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    // Date Range Picker
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                              selectedDateRange == null
                                  ? "Pilih Periode"
                                  : "${formatDisplayDate(selectedDateRange!.start)} - ${formatDisplayDate(selectedDateRange!.end)}",
                              overflow: TextOverflow.ellipsis,
                            ),
                            onPressed: () async {
                              DateTimeRange? picked = await showDateRangePicker(
                                context: context,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2030),
                                initialDateRange: selectedDateRange,
                              );
                              if (picked != null) {
                                setState(() => selectedDateRange = picked);
                                fetchData();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Lokasi Filters
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: selectedProvinsi,
                            decoration: const InputDecoration(
                              labelText: "Provinsi",
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            ),
                            items: provinsiList.map((item) {
                              return DropdownMenuItem(
                                value: item['provinsi_id'].toString(),
                                child: Text(item['nama_provinsi']),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() => selectedProvinsi = val);
                              if (val != null) getKabupaten(val);
                              fetchData();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: selectedKabupaten,
                            decoration: const InputDecoration(
                              labelText: "Kabupaten",
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            ),
                            items: kabupatenList.map((item) {
                              return DropdownMenuItem(
                                value: item['kota_id'].toString(),
                                child: Text(item['kota_nama']),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() => selectedKabupaten = val);
                              if (val != null) getKecamatan(val);
                              fetchData();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: selectedKecamatan,
                            decoration: const InputDecoration(
                              labelText: "Kecamatan",
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            ),
                            items: kecamatanList.map((item) {
                              return DropdownMenuItem(
                                value: item['kecamatan_id'].toString(),
                                child: Text(item['nama_kecamatan']),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() => selectedKecamatan = val);
                              if (val != null) getDesa(val);
                              fetchData();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: selectedDesa,
                            decoration: const InputDecoration(
                              labelText: "Desa",
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            ),
                            items: desaList.map((item) {
                              return DropdownMenuItem(
                                value: item['desa_id'].toString(),
                                child: Text(item['nama_desa']),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() => selectedDesa = val);
                              fetchData();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const Divider(),

          // === DATA SECTION ===
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : data == null
                    ? const Center(child: Text("Data tidak tersedia"))
                    : Column(
                        children: [
                          const SizedBox(height: 6),
                          const Text(
                            "GRAFIK Z-SCORE (Terbaru per Pasien)",
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),

                          SizedBox(
                            height: 240,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _buildRekapCard(
                                    title: "Rekap Kategori BB",
                                    child: _buildBarAndPie(rekapBB),
                                  ),
                                  const SizedBox(width: 16),
                                  _buildRekapCard(
                                    title: "Rekap Kategori TB",
                                    child: _buildBarAndPie(rekapTB),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const Divider(),
                          const Text(
                            "LIST PASIEN (Z-Score Terbaru)",
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),

                          Expanded(
                            child: ListView.builder(
                              itemCount: listPasien.length,
                              itemBuilder: (context, index) {
                                final p = listPasien[index];
                                final nama = (p['nama'] ?? '-').toString();
                                final jk = (p['jenis_kelamin'] ?? '').toString();
                                final usia = (p['usia'] ?? '').toString();
                                final bb = (p['berat_badan'] ?? '').toString();
                                final tb = (p['tinggi_badan'] ?? '').toString();
                                final zbb = (p['z_bb'] ?? '').toString();
                                final ztb = (p['z_tb'] ?? '').toString();
                                final kbb = (p['kategori_bb'] ?? '-').toString();
                                final ktb = (p['kategori_tb'] ?? '-').toString();
                                final created = (p['created_at'] ?? '').toString();

                                final Color statusColor = _statusColor(kbb);

                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: ListTile(
                                    title: Text("$nama ${jk.isNotEmpty ? "($jk)" : ""}"),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 2),
                                        Text("Usia (catatan): $usia bln"),
                                        Text("BB/TB: $bb kg / $tb cm"),
                                        Text("Z-BB / Z-TB: $zbb / $ztb"),
                                        Text("Tanggal: $created"),
                                      ],
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                                          decoration: BoxDecoration(
                                            color: statusColor,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            kbb,
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.blueGrey.shade600,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            ktb,
                                            style: const TextStyle(color: Colors.white),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  // ===================== Widget Kecil =====================
  Widget _buildRekapCard({required String title, required Widget child}) {
    return SizedBox(
      // width: 380,
      child: Card(
        elevation: 2,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBarAndPie(Map<String, int> rekap) {
    if (rekap.isEmpty) {
      return const Center(child: Text("Tidak ada data"));
    }
    final keys = rekap.keys.toList();
    final values = keys.map((k) => rekap[k] ?? 0).toList();

    return Row(
      children: [
        // Bar Chart
        SizedBox(
          width: 300,
          child: BarChart(
            BarChartData(
              borderData: FlBorderData(show: false),
              gridData: FlGridData(show: false),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx >= 0 && idx < keys.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            keys[idx],
                            style: const TextStyle(fontSize: 10),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              barGroups: List.generate(keys.length, (i) {
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: values[i].toDouble(),
                      width: 16,
                      color: _colorByIndex(i),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Pie Chart
        SizedBox(
          width: 160,
          child: PieChart(
            PieChartData(
              sections: List.generate(keys.length, (i) {
                return PieChartSectionData(
                  value: values[i].toDouble(),
                  color: _colorByIndex(i),
                  title: '${values[i]}',
                  radius: 55,
                  titleStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              }),
              sectionsSpace: 2,
              centerSpaceRadius: 32,
            ),
          ),
        ),
      ],
    );
  }

  Color _colorByIndex(int i) {
    const palette = [
      Colors.teal,
      Colors.orangeAccent,
      Colors.redAccent,
      Colors.blue,
      Colors.green,
      Colors.purple,
      Colors.brown,
      Colors.indigo,
      Colors.cyan,
      Colors.pink,
    ];
    return palette[i % palette.length];
  }

  Color _statusColor(String kategoriBB) {
    final k = kategoriBB.toLowerCase();
    if (k.contains('kurus') || k.contains('gizi kurang') || k.contains('sangat kurus')) {
      return Colors.redAccent;
    }
    if (k.contains('gemuk') || k.contains('obes')) {
      return Colors.orangeAccent;
    }
    return Colors.green; // default: normal/cukup
    // Sesuaikan dengan label di datamu (mis: "Gizi Normal", "Obesitas", "Berisiko Kurus", dll)
  }

  // ===================== Export Excel =====================
  Future<void> _exportToExcel(BuildContext context, Map<String,int> rekapBB, Map<String,int> rekapTB, List<Map<String,dynamic>> listPasien) async {
    try {
      final excel = Excel.createExcel();

      // Ringkasan
      final sh1 = excel['Ringkasan'];
      sh1.appendRow(['Total pasien (data z-score terbaru)', listPasien.length]);
      sh1.appendRow(['Waktu export', DateTime.now().toString()]);

      // Rekap BB
      final sh2 = excel['Rekap Kategori BB'];
      sh2.appendRow(['Kategori', 'Jumlah']);
      for (final e in rekapBB.entries) {
        sh2.appendRow([e.key, e.value]);
      }

      // Rekap TB
      final sh3 = excel['Rekap Kategori TB'];
      sh3.appendRow(['Kategori', 'Jumlah']);
      for (final e in rekapTB.entries) {
        sh3.appendRow([e.key, e.value]);
      }

      // Detail Terbaru
      final sh4 = excel['Detail Terbaru'];
      sh4.appendRow([
        'ID Pasien','Nama','JK','Usia (bln)','BB (kg)','TB (cm)',
        'Z-BB','Z-TB','Kategori BB','Kategori TB','Created At',
        'Provinsi','Kota','Kecamatan','Desa'
      ]);
      for (final p in listPasien) {
        sh4.appendRow([
          p['pasien_id'] ?? '',
          p['nama'] ?? '',
          p['jenis_kelamin'] ?? '',
          p['usia'] ?? '',
          p['berat_badan'] ?? '',
          p['tinggi_badan'] ?? '',
          p['z_bb'] ?? '',
          p['z_tb'] ?? '',
          p['kategori_bb'] ?? '',
          p['kategori_tb'] ?? '',
          p['created_at'] ?? '',
          p['id_provinsi'] ?? '',
          p['id_kota'] ?? '',
          p['id_kecamatan'] ?? '',
          p['id_desa'] ?? '',
        ]);
      }

      final bytes = excel.save();
      if (bytes == null) throw 'Gagal generate bytes Excel';

      final dir = await getApplicationDocumentsDirectory();
      final filePath = '${dir.path}/Laporan_ZScore_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File(filePath)..createSync(recursive: true)..writeAsBytesSync(bytes);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File tersimpan di: $filePath')),
      );
      await OpenFile.open(file.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal export: $e'), backgroundColor: Colors.red),
      );
    }
  }
}
