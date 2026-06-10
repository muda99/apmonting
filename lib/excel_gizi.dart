// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:excel/excel.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:open_file/open_file.dart';

// class ExportExcelButton extends StatelessWidget {
//   final List<dynamic> listAnak;
//   const ExportExcelButton({super.key, required this.listAnak});

//   Future<void> exportToExcel(BuildContext context) async {
//     final excel = Excel.createExcel();
//     final sheet = excel['Laporan Gizi'];

//     // ✅ Header
//     sheet.appendRow([
//       TextCellValue("ID Pasien"),
//       TextCellValue("Nama"),
//       TextCellValue("Umur"),
//       TextCellValue("Desa"),
//       TextCellValue("Status Gizi"),
//       TextCellValue("Energi"),
//       TextCellValue("Protein"),
//       TextCellValue("Lemak"),
//       TextCellValue("Karbohidrat"),
//       TextCellValue("Serat"),
//       TextCellValue("Air"),
//     ]);

//     // ✅ Data pasien
//     for (var anak in listAnak) {
//       final konsumsi = anak['total_konsumsi'];
//       sheet.appendRow([
//         TextCellValue(anak['pasien_id'].toString()),
//         TextCellValue(anak['nama'].toString()),
//         TextCellValue(anak['umur'].toString()),
//         TextCellValue(anak['desa'].toString()),
//         TextCellValue(anak['status_gizi'].toString()),
//         DoubleCellValue((konsumsi['energi'] as num).toDouble()),
//         DoubleCellValue((konsumsi['protein'] as num).toDouble()),
//         DoubleCellValue((konsumsi['lemak'] as num).toDouble()),
//         DoubleCellValue((konsumsi['karbohidrat'] as num).toDouble()),
//         DoubleCellValue((konsumsi['serat'] as num).toDouble()),
//         DoubleCellValue((konsumsi['air'] as num).toDouble()),
//       ]);
//     }

//     // ✅ Simpan ke file
//     final dir = await getApplicationDocumentsDirectory();
//     final file = File("${dir.path}/laporan_gizi.xlsx")
//       ..createSync(recursive: true)
//       ..writeAsBytesSync(excel.save()!);

//     // ✅ Buka file langsung
//     await OpenFile.open(file.path);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return ElevatedButton.icon(
//       icon: const Icon(Icons.download),
//       label: const Text("Export Excel"),
//       onPressed: () => exportToExcel(context),
//     );
//   }
// }
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';

class ExportExcelButton extends StatelessWidget {
  final List<dynamic> listAnak;
  const ExportExcelButton({super.key, required this.listAnak});

  Future<void> exportToExcel(BuildContext context) async {
    if (listAnak.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data untuk diexport')),
      );
      return;
    }

    final excel = Excel.createExcel();
    final sheet = excel['Laporan Gizi'];

    // Header (pakai String biasa)
    sheet.appendRow([
      'ID Pasien',
      'Nama',
      'Umur',
      'Desa',
      'Status Gizi',
      'Energi',
      'Protein',
      'Lemak',
      'Karbohidrat',
      'Serat',
      'Air',
    ]);

    // Data
    for (final raw in listAnak) {
      final anak = (raw as Map<String, dynamic>);
      final konsumsi = (anak['total_konsumsi'] as Map?) ?? const {};

      sheet.appendRow([
        (anak['pasien_id'] ?? '').toString(),
        (anak['nama'] ?? '').toString(),
        (anak['umur'] ?? '').toString(),
        (anak['desa'] ?? '').toString(),
        (anak['status_gizi'] ?? '').toString(),
        (konsumsi['energi'] as num?) ?? 0,
        (konsumsi['protein'] as num?) ?? 0,
        (konsumsi['lemak'] as num?) ?? 0,
        (konsumsi['karbohidrat'] as num?) ?? 0,
        (konsumsi['serat'] as num?) ?? 0,
        (konsumsi['air'] as num?) ?? 0,
      ]);
    }

    try {
      final bytes = excel.save();
      if (bytes == null) throw 'Gagal membuat file Excel';

      final dir = await getApplicationDocumentsDirectory();
      final path =
          '${dir.path}/laporan_gizi_${DateTime.now().millisecondsSinceEpoch}.xlsx';

      final file = File(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);

      // Info + buka file
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File tersimpan di: $path')),
      );
      await OpenFile.open(file.path);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal export: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.download),
      label: const Text('Export Excel'),
      onPressed: () => exportToExcel(context),
    );
  }
}
