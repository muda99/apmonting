import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';

class HfaChartByPasien extends StatefulWidget {
  final int pasienId;
  const HfaChartByPasien({super.key, required this.pasienId});

  @override
  State<HfaChartByPasien> createState() => _HfaChartByPasienState();
}

class _HfaChartByPasienState extends State<HfaChartByPasien> {
  Map<String, dynamic>? data;
  bool loading = true;
  String? error;

  // Ganti sesuai server kamu
  final String baseUrl = "https://domainmu/api/hfa_chart_by_pasien";
  final Map<String, String> extraHeaders = const {
    "Content-Type": "application/json",
    // "Authorization": "Bearer <TOKEN_JIKA_PERLU>",
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final res = await http.post(
        Uri.parse(baseUrl),
        headers: extraHeaders,
        body: jsonEncode({"id_pasien": widget.pasienId}),
      );
      if (res.statusCode == 200) {
        setState(() { data = jsonDecode(res.body); loading = false; });
      } else {
        setState(() { error = "HTTP ${res.statusCode}: ${res.body}"; loading = false; });
      }
    } catch (e) {
      setState(() { error = e.toString(); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Gagal memuat: $error", textAlign: TextAlign.center),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text("Coba lagi"),
            ),
          ],
        ),
      );
    }
    if (data == null || data!['status'] != 'ok') {
      return const Center(child: Text("Data tidak tersedia"));
    }

    final domain = data!['domain'] as Map<String, dynamic>;
    final linesJson = (data!['lines'] as List);
    final childPoint = data!['child_point']; // {x: ..., y: ...} atau null
    final zTb = data!['z_tb'];
    final kategoriTb = data!['kategori_tb'];
    final usiaBulan = data!['usia_bulan'];

    // konversi garis ke LineChartBarData
    final List<LineChartBarData> lineBars = [];
    Color colorForZ(num z) {
      if (z == 0) return Colors.green;       // 0 SD
      if (z == -2 || z == 2) return Colors.pink; // ±2 SD
      return Colors.grey;                    // ±3 SD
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

    // Tambahkan titik anak sebagai satu seri dengan dot aktif
    if (childPoint != null) {
      final cx = (childPoint['x'] as num).toDouble();
      final cy = (childPoint['y'] as num).toDouble();
      lineBars.add(LineChartBarData(
        spots: [FlSpot(cx, cy)],
        isCurved: false,
        barWidth: 0, // hanya dot
        color: Colors.transparent,
        dotData: FlDotData(
          show: true,
          getDotPainter: (s, p, bar, i) =>
              FlDotCirclePainter(radius: 4, color: Colors.blueAccent, strokeWidth: 2, strokeColor: Colors.white),
        ),
      ));
    }

    double minX = (domain['minX'] as num).toDouble();
    double maxX = (domain['maxX'] as num).toDouble();
    double minY = (domain['minY'] as num).toDouble();
    double maxY = (domain['maxY'] as num).toDouble();

    String monthToLabel(double m) {
      final mi = m.round();
      // Tampilkan label tiap 6 bulan, contoh: "24", "30", "36" -> atau "2y", "2.5y"
      if (mi % 6 == 0) {
        final years = mi ~/ 12;
        final rem = mi % 12;
        if (rem == 0) return "${years}y";
        if (rem == 6) return "${years}.5y";
      }
      return "";
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header info pasien
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  "Kurva WHO HFA (ID: ${data!['pasien']['id']}, JK: ${data!['pasien']['jk']})",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
            ],
          ),
        ),

        // Chart
        SizedBox(
          height: 300,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: LineChart(
              LineChartData(
                minX: minX,
                maxX: maxX,
                minY: minY,
                maxY: maxY,
                gridData: const FlGridData(show: true),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    axisNameWidget: const Text("Tinggi (cm)"),
                    axisNameSize: 18,
                    sideTitles: SideTitles(showTitles: true, reservedSize: 38),
                  ),
                  bottomTitles: AxisTitles(
                    axisNameWidget: const Text("Usia (bulan)"),
                    axisNameSize: 18,
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 6, // label tiap 6 bulan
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
        ),

        // Legend
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _legendDot(color: Colors.grey, label: "-3 SD"),
              _legendDot(color: Colors.pink, label: "-2 SD"),
              _legendDot(color: Colors.green, label: "0 SD"),
              _legendDot(color: Colors.pink, label: "+2 SD"),
              _legendDot(color: Colors.grey, label: "+3 SD"),
              _legendDot(color: Colors.blueAccent, label: "Titik Anak"),
            ],
          ),
        ),

        // Ringkasan titik anak (jika ada)
        if (childPoint != null) Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.blueAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Usia: ${usiaBulan} bln, Tinggi: ${(childPoint['y'] as num).toStringAsFixed(1)} cm\n"
                      "Z TB/U: ${zTb ?? '-'}  •  Kategori: ${kategoriTb ?? '-'}",
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _legendDot({required Color color, required String label}) {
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
