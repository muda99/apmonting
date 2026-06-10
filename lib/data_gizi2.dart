import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
// import 'package:excel/excel.dart';
import 'package:excel/excel.dart' hide Border;  // Tambahkan ini
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';

class DataGizi extends StatefulWidget {
  const DataGizi({super.key});

  @override
  State<DataGizi> createState() => _DataGiziState();
}

class _DataGiziState extends State<DataGizi> {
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

  String baseUrl = "https://kithadev.my.id/monting/api";

  @override
  void initState() {
    super.initState();
    getProvinsi();
    fetchData();
  }

  // Format date to ddMMyyyy for display
  // String formatDisplayDate(DateTime date) {
  //   return "${date.day.toString().padLeft(2, '0')}${date.month.toString().padLeft(2, '0')}${date.year}";
  // }

  String formatDisplayDate(DateTime date) {
  return "${date.day.toString().padLeft(2, '0')}"
         "-${date.month.toString().padLeft(2, '0')}"
         "-${date.year}";
}

  // Format date to yyyyMMdd for API
  String formatApiDate(DateTime date) {
    return "${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}";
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
      "tanggal_mulai": selectedDateRange != null 
          ? formatApiDate(selectedDateRange!.start)
          : null,
      "tanggal_selesai": selectedDateRange != null
          ? formatApiDate(selectedDateRange!.end)
          : null,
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
        actions: [
          if (data != null && data!['list_anak'] != null)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: () => _exportToExcel(context),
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
                    
                    // Location Filters in Rows
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: selectedProvinsi,
                            decoration: InputDecoration(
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
                              getKabupaten(val!);
                              fetchData();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: selectedKabupaten,
                            decoration: InputDecoration(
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
                              getKecamatan(val!);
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
                            decoration: InputDecoration(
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
                              getDesa(val!);
                              fetchData();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: selectedDesa,
                            decoration: InputDecoration(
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
                         Center(
                             child: Text( "GRAFIK",
                               style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                            ),
                           ),
                          // Grafik rekap (scrollable bar chart)
                          // SizedBox(
                          //   height: 220,
                          //   child: SingleChildScrollView(
                          //     scrollDirection: Axis.horizontal,
                          //     child: SizedBox(
                          //       width: 360,
                          //       child: BarChart(
                          //         BarChartData(
                          //           borderData: FlBorderData(show: false),
                          //           titlesData: FlTitlesData(
                          //             leftTitles: AxisTitles(
                          //               sideTitles:
                          //                   SideTitles(showTitles: true),
                          //             ),
                          //             bottomTitles: AxisTitles(
                          //               sideTitles: SideTitles(
                          //                 showTitles: true,
                          //                 getTitlesWidget: (value, meta) {
                          //                   switch (value.toInt()) {
                          //                     case 0:
                          //                       return const Text("Kurang");
                          //                     case 1:
                          //                       return const Text("Cukup");
                          //                     case 2:
                          //                       return const Text("Berlebih");
                          //                     default:
                          //                       return const Text("");
                          //                   }
                          //                 },
                          //               ),
                          //             ),
                          //           ),
                          //           barGroups: [
                          //             BarChartGroupData(x: 0, barRods: [
                          //               BarChartRodData(
                          //                 toY: (data!['rekapitulasi']['Kurang']
                          //                         ?? 0)
                          //                     .toDouble(),
                          //                 color: Colors.redAccent,
                          //                 width: 40,
                          //               )
                          //             ]),
                          //             BarChartGroupData(x: 1, barRods: [
                          //               BarChartRodData(
                          //                 toY: (data!['rekapitulasi']['Cukup'] ??
                          //                         0)
                          //                     .toDouble(),
                          //                 color: Colors.green,
                          //                 width: 40,
                          //               )
                          //             ]),
                          //             BarChartGroupData(x: 2, barRods: [
                          //               BarChartRodData(
                          //                 toY: (data!['rekapitulasi']
                          //                             ['Berlebih'] ??
                          //                         0)
                          //                     .toDouble(),
                          //                 color: Colors.orangeAccent,
                          //                 width: 40,
                          //               )
                          //             ]),
                          //           ],
                          //         ),
                          //       ),
                          //     ),
                          //   ),
                          // ),

                          SizedBox(
                          height: 220,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                // Bar Chart (existing)
                                SizedBox(
                                  width: 360,
                                  child: BarChart(
                                    BarChartData(
                                      borderData: FlBorderData(show: false),
                                      titlesData: FlTitlesData(
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(showTitles: true),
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
                                            toY: (data!['rekapitulasi']['Kurang'] ?? 0).toDouble(),
                                            color: Colors.redAccent,
                                            width: 40,
                                          )
                                        ]),
                                        BarChartGroupData(x: 1, barRods: [
                                          BarChartRodData(
                                            toY: (data!['rekapitulasi']['Cukup'] ?? 0).toDouble(),
                                            color: Colors.green,
                                            width: 40,
                                          )
                                        ]),
                                        BarChartGroupData(x: 2, barRods: [
                                          BarChartRodData(
                                            toY: (data!['rekapitulasi']['Berlebih'] ?? 0).toDouble(),
                                            color: Colors.orangeAccent,
                                            width: 40,
                                          )
                                        ]),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 20),

                                // Pie Chart (new)
                                SizedBox(
                                  width: 360,
                                  child: PieChart(
                                    PieChartData(
                                      sections: [
                                        PieChartSectionData(
                                          value: (data!['rekapitulasi']['Kurang'] ?? 0).toDouble(),
                                          color: Colors.redAccent,
                                          title: '${data!['rekapitulasi']['Kurang'] ?? 0}',
                                          radius: 60,
                                          titleStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        PieChartSectionData(
                                          value: (data!['rekapitulasi']['Cukup'] ?? 0).toDouble(),
                                          color: Colors.green,
                                          title: '${data!['rekapitulasi']['Cukup'] ?? 0}',
                                          radius: 60,
                                          titleStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        PieChartSectionData(
                                          value: (data!['rekapitulasi']['Berlebih'] ?? 0).toDouble(),
                                          color: Colors.orangeAccent,
                                          title: '${data!['rekapitulasi']['Berlebih'] ?? 0}',
                                          radius: 60,
                                          titleStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                      sectionsSpace: 2,
                                      centerSpaceRadius: 40,
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 20),

                                // Line Chart (new)
                                SizedBox(
                                  width: 360,
                                  child: LineChart(
                                    LineChartData(
                                      gridData: FlGridData(show: true),
                                      titlesData: FlTitlesData(
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(showTitles: true),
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
                                      borderData: FlBorderData(
                                        show: true,
                                        border: Border.all(color: const Color(0xff37434d), width: 1),
                                      ),
                                      lineBarsData: [
                                        LineChartBarData(
                                          spots: [
                                            FlSpot(0, (data!['rekapitulasi']['Kurang'] ?? 0).toDouble()),
                                            FlSpot(1, (data!['rekapitulasi']['Cukup'] ?? 0).toDouble()),
                                            FlSpot(2, (data!['rekapitulasi']['Berlebih'] ?? 0).toDouble()),
                                          ],
                                          isCurved: true,
                                          color: Colors.blue,
                                          barWidth: 4,
                                          belowBarData: BarAreaData(show: false),
                                          dotData: FlDotData(show: true),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                          const Divider(),

                           Center(
                             child: Text( "LIST PASIEN",
                               style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                            ),
                           ),

                          // List anak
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
Future<void> _exportToExcel(BuildContext context) async {
  if (data == null || data!['list_anak'] == null) return;

  final excel = Excel.createExcel();
  final sheet = excel['Laporan Gizi'];

  // Header (pakai String biasa)
  sheet.appendRow([
    'No',
    'Nama',
    'Umur',
    'Desa',
    'Status Gizi',
    'Energi (kkal)',
    'Protein (g)',
    'Lemak (g)',
    'Karbohidrat (g)',
    'Serat (g)',
    'Air (ml)',
  ]);

  // Data (pakai String/num biasa)
  final list = (data!['list_anak'] as List);
  for (int i = 0; i < list.length; i++) {
    final anak = list[i] as Map<String, dynamic>;
    final konsumsi = (anak['total_konsumsi'] as Map?) ?? {};

    sheet.appendRow([
      i + 1,
      (anak['nama'] ?? '-').toString(),
      (anak['umur'] ?? '-').toString(),
      (anak['desa'] ?? '-').toString(),
      (anak['status_gizi'] ?? '-').toString(),
      (konsumsi['energi'] as num?) ?? 0,
      (konsumsi['protein'] as num?) ?? 0,
      (konsumsi['lemak'] as num?) ?? 0,
      (konsumsi['karbohidrat'] as num?) ?? 0,
      (konsumsi['serat'] as num?) ?? 0,
      (konsumsi['air'] as num?) ?? 0,
    ]);
  }

  try {
    // Simpan file
    final bytes = excel.save();
    if (bytes == null) throw 'Gagal generate bytes Excel';

    final dir = await getApplicationDocumentsDirectory();
    final filePath =
        '${dir.path}/Laporan_Gizi_${DateTime.now().millisecondsSinceEpoch}.xlsx';
    final file = File(filePath)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File tersimpan di: $filePath')),
      );
    }

    await OpenFile.open(file.path);
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal export: $e'), backgroundColor: Colors.red),
      );
    }
  }
}

  // Future<void> _exportToExcel(BuildContext context) async {
  //   if (data == null || data!['list_anak'] == null) return;

  //   final excel = Excel.createExcel();
  //   final sheet = excel['Laporan Gizi'];

  //   // Header
  //   sheet.appendRow([
  //     TextCellValue("No"),
  //     TextCellValue("Nama"),
  //     TextCellValue("Umur"),
  //     TextCellValue("Desa"),
  //     TextCellValue("Status Gizi"),
  //     TextCellValue("Energi (kkal)"),
  //     TextCellValue("Protein (g)"),
  //     TextCellValue("Lemak (g)"),
  //     TextCellValue("Karbohidrat (g)"),
  //     TextCellValue("Serat (g)"),
  //     TextCellValue("Air (ml)"),
  //   ]);

  //   // Data
  //   for (int i = 0; i < (data!['list_anak'] as List).length; i++) {
  //     final anak = (data!['list_anak'] as List)[i];
  //     final konsumsi = anak['total_konsumsi'] ?? {};
      
  //     sheet.appendRow([
  //       TextCellValue((i + 1).toString()),
  //       TextCellValue(anak['nama']?.toString() ?? '-'),
  //       TextCellValue(anak['umur']?.toString() ?? '-'),
  //       TextCellValue(anak['desa']?.toString() ?? '-'),
  //       TextCellValue(anak['status_gizi']?.toString() ?? '-'),
  //       DoubleCellValue((konsumsi['energi'] as num?)?.toDouble() ?? 0),
  //       DoubleCellValue((konsumsi['protein'] as num?)?.toDouble() ?? 0),
  //       DoubleCellValue((konsumsi['lemak'] as num?)?.toDouble() ?? 0),
  //       DoubleCellValue((konsumsi['karbohidrat'] as num?)?.toDouble() ?? 0),
  //       DoubleCellValue((konsumsi['serat'] as num?)?.toDouble() ?? 0),
  //       DoubleCellValue((konsumsi['air'] as num?)?.toDouble() ?? 0),
  //     ]);
  //   }

  //   // Save file
  //   try {
  //     final dir = await getApplicationDocumentsDirectory();
  //     final filePath = "${dir.path}/Laporan_Gizi_${DateTime.now().millisecondsSinceEpoch}.xlsx";
  //     final file = File(filePath)
  //       ..createSync(recursive: true)
  //       ..writeAsBytesSync(excel.save()!);

  //     // Show success message
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text("File tersimpan di: $filePath"),
  //           duration: const Duration(seconds: 3),
  //         ),
  //       );
  //     }

  //     // Open the file
  //     await OpenFile.open(file.path);
  //   } catch (e) {
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text("Gagal export: $e"),
  //           backgroundColor: Colors.red,
  //         ),
  //       );
  //     }
  //   }
  // }
}