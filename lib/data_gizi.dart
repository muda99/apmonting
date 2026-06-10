import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';

class LaporanGiziPage extends StatefulWidget {
  const LaporanGiziPage({super.key});

  @override
  State<LaporanGiziPage> createState() => _LaporanGiziPageState();
}

class _LaporanGiziPageState extends State<LaporanGiziPage> {
  bool loading = true;
  Map<String, dynamic>? data;

  // filter
  DateTimeRange? selectedDateRange;
  String? selectedProvinsi;
  String? selectedKabupaten;
  String? selectedKecamatan;
  String? selectedDesa;

  // list data wilayah
  List provinsiList = [];
  List kabupatenList = [];
  List kecamatanList = [];
  List desaList = [];

  String baseUrl = "https://kithadev.my.id/monting/api"; // ganti sesuai domain Anda

  @override
  void initState() {
    super.initState();
    getProvinsi(); // load provinsi dulu
    fetchData(); // load laporan default (bulan ini)
  }

  // ===================== WILAYAH API =====================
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
    final res = await http.post(Uri.parse("$baseUrl/get_kota"),
        body: {"id_provinsi": provinsiId});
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
    final res = await http.post(Uri.parse("$baseUrl/get_kecamatan"),
        body: {"id_kota": kabupatenId});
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
    final res = await http.post(Uri.parse("$baseUrl/get_desa"),
        body: {"id_kecamatan": kecamatanId});
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      setState(() {
        desaList = body['data'];
        selectedDesa = null;
      });
    }
  }

  // ===================== FETCH DATA LAPORAN =====================
  Future<void> fetchData() async {
    setState(() => loading = true);

    final url = Uri.parse("$baseUrl/laporan_gizi_list");
    final body = {
      "id_provinsi": selectedProvinsi,
      "id_kabupaten": selectedKabupaten,
      "id_kecamatan": selectedKecamatan,
      "desa_id": selectedDesa,
      "tanggal_mulai": selectedDateRange?.start.toString().split(" ")[0],
      "tanggal_selesai": selectedDateRange?.end.toString().split(" ")[0],
    };

    final res = await http.post(url, body: jsonEncode(body), headers: {
      "Content-Type": "application/json"
    });

    if (res.statusCode == 200) {
      setState(() {
        data = jsonDecode(res.body);
        loading = false;
      });
    } else {
      setState(() => loading = false);
    }
  }

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Laporan Gizi Anak"),
        backgroundColor: Colors.teal,
      ),
      body: Column(
        children: [
          // === FILTER SECTION ===
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                // Pilih tanggal
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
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
                        child: Text(selectedDateRange == null
                            ? "Pilih Periode"
                            : "${selectedDateRange!.start.toLocal()} - ${selectedDateRange!.end.toLocal()}"),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Provinsi
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: selectedProvinsi,
                  hint: const Text("Pilih Provinsi"),
                  items: provinsiList.map((item) {
                    return DropdownMenuItem(
                      value: item['provinsi_id'].toString(),
                      child: Text(item['nama_provinsi']),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => selectedProvinsi = val);
                    getKabupaten(val!);
                    fetchData();
                  },
                ),
                const SizedBox(height: 8),

                // Kabupaten
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: selectedKabupaten,
                  hint: const Text("Pilih Kabupaten"),
                  items: kabupatenList.map((item) {
                    return DropdownMenuItem(
                      value: item['kota_id'].toString(),
                      child: Text(item!['kota_nama']),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => selectedKabupaten = val);
                    getKecamatan(val!);
                    fetchData();
                  },
                ),
                const SizedBox(height: 8),

                // Kecamatan
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: selectedKecamatan,
                  hint: const Text("Pilih Kecamatan"),
                  items: kecamatanList.map((item) {
                    return DropdownMenuItem(
                      value: item['kecamatan_id'].toString(),
                      child: Text(item['nama_kecamatan']),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => selectedKecamatan = val);
                    getDesa(val!);
                    fetchData();
                  },
                ),
                const SizedBox(height: 8),

                // Desa
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: selectedDesa,
                  hint: const Text("Pilih Desa"),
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
              ],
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

                           Center(
                             child: Text( "GRAFIK",
                               style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                            ),
                           ),

                          
                          // Grafik rekap (scrollable bar chart)
                          SizedBox(
                            height: 220,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: SizedBox(
                                width: 360,
                                child: BarChart(
                                  BarChartData(
                                    borderData: FlBorderData(show: false),
                                    titlesData: FlTitlesData(
                                      leftTitles: AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: true),
                                      ),
                                      bottomTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          getTitlesWidget: (value, meta) {
                                            switch (value.toInt()) {
                                              case 0:
                                                return const Text("Kurang");
                                              case 1:
                                                return const Text("Cukup");
                                              case 2:
                                                return const Text("Berlebih");
                                              default:
                                                return const Text("");
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                    barGroups: [
                                      BarChartGroupData(x: 0, barRods: [
                                        BarChartRodData(
                                          toY: (data!['rekapitulasi']['Kurang']
                                                  ?? 0)
                                              .toDouble(),
                                          color: Colors.redAccent,
                                          width: 40,
                                        )
                                      ]),
                                      BarChartGroupData(x: 1, barRods: [
                                        BarChartRodData(
                                          toY: (data!['rekapitulasi']['Cukup'] ??
                                                  0)
                                              .toDouble(),
                                          color: Colors.green,
                                          width: 40,
                                        )
                                      ]),
                                      BarChartGroupData(x: 2, barRods: [
                                        BarChartRodData(
                                          toY: (data!['rekapitulasi']
                                                      ['Berlebih'] ??
                                                  0)
                                              .toDouble(),
                                          color: Colors.orangeAccent,
                                          width: 40,
                                        )
                                      ]),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const Divider(),

                          // List anak
                          Center(
                             child: Text( "LIST PASIEN",
                               style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                            ),
                           ),
                          Expanded(
                            child: ListView.builder(
                              itemCount: (data!['list_anak'] as List).length,
                              itemBuilder: (context, index) {
                                final anak =
                                    (data!['list_anak'] as List)[index];
                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  child: ListTile(
                                    title: Text(
                                        "${anak['nama']} (${anak['umur']})"),
                                    subtitle: Text("Desa: ${anak['desa']}"),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 4, horizontal: 10),
                                      decoration: BoxDecoration(
                                        color: anak['status_gizi'] == "Kurang"
                                            ? Colors.redAccent
                                            : anak['status_gizi'] == "Berlebih"
                                                ? Colors.orangeAccent
                                                : Colors.green,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        anak['status_gizi'],
                                        style: const TextStyle(
                                            color: Colors.white),
                                      ),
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
}
