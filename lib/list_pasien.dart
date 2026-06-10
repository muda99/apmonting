import 'package:apmonting/edit_pasien.dart';
import 'package:apmonting/tambah_pasien.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ListDataPasien extends StatefulWidget {
  @override
  _ListDataPasienState createState() => _ListDataPasienState();
}

class _ListDataPasienState extends State<ListDataPasien> {
  List<dynamic> dataPasien = [];
  List<dynamic> filteredPasien = [];
  bool isLoading = true;
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    _fetchPasien();
  }

  Future<void> _fetchPasien() async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/list_pasien');
    var request = http.MultipartRequest('POST', url);
    request.fields['nama'] = "";

    try {
      final response = await request.send();
      final res = await http.Response.fromStream(response);
      final data = jsonDecode(res.body);
      if (data['status'] == 'success') {
        setState(() {
          dataPasien = data['data'];
          filteredPasien = dataPasien;
          isLoading = false;
        });
      } else {
        setState(() {
          dataPasien = [];
          filteredPasien = [];
          isLoading = false;
        });
      }
    } catch (e) {
      print("Error: $e");
      setState(() => isLoading = false);
    }
  }

  void _searchPasien(String query) {
    final results = dataPasien.where((item) {
      final nama = item['nama'].toLowerCase();
      return nama.contains(query.toLowerCase());
    }).toList();

    setState(() => filteredPasien = results);
  }

  int hitungUmurBulan(String tanggalLahir) {
    DateTime birthDate = DateTime.parse(tanggalLahir);
    DateTime today = DateTime.now();
    int tahun = today.year - birthDate.year;
    int bulan = today.month - birthDate.month;
    int totalBulan = (tahun * 12) + bulan;
    if (today.day < birthDate.day) totalBulan -= 1;
    return totalBulan;
  }

  String formatTanggal(String tanggal) {
    DateTime date = DateTime.parse(tanggal);
    return DateFormat("d MMMM yyyy", "id_ID").format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Data Recall"),
        backgroundColor: Colors.teal,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchController,
              onChanged: _searchPasien,
              decoration: InputDecoration(
                hintText: "Cari nama pasien...",
                prefixIcon: Icon(Icons.search),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          _searchPasien('');
                        },
                      )
                    : null,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator())
                : filteredPasien.isEmpty
                    ? Center(child: Text("Tidak ada data pasien"))
                    : ListView.builder(
                        padding: EdgeInsets.only(bottom: 80),
                        itemCount: filteredPasien.length,
                        itemBuilder: (context, index) {
                          final pasien = filteredPasien[index];
                          final umurBulan =
                              hitungUmurBulan(pasien['tanggal_lahir']);
                          final jk = pasien['jenis_kelamin'];
                          final isLaki = jk == 'L';
                          final genderColor = isLaki
                              ? Colors.blue.shade300
                              : Colors.pink.shade300;
                          final genderIcon = isLaki ? Icons.male : Icons.female;
                          final genderText = isLaki ? 'Laki-laki' : 'Perempuan';

                          final infoItems = {
                            'ID.Pasien': pasien[
                                'pasien_id'], //(ID.${pasien['pasien_id']})
                            'Lahir': formatTanggal(pasien['tanggal_lahir']),
                            'Umur': '$umurBulan bulan',
                            'Orangtua': pasien['nama_ortu'],
                            'Alamat': pasien['alamat'],
                          };

                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 3,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Nama Pasien + ID
                                      Expanded(
                                        child:Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    // Nama Pasien
    Expanded(
      child: Text(
        '${pasien['nama']}',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
        softWrap: true,
        overflow: TextOverflow.visible,
      ),
    ),

    // Tombol Edit
    IconButton(
      icon: const Icon(Icons.edit, color: Colors.green),
      onPressed: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EditPasienPage(pasien: pasien),
          ),
        );
        if (result == true) {
          _fetchPasien(); // refresh setelah edit
        }
      },
    ),
  ],
),

                                      ),

                                      // Gender Chip
                                      Chip(
                                        backgroundColor: genderColor,
                                        label: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(genderIcon,
                                                size: 16, color: Colors.white),
                                            const SizedBox(width: 4),
                                            Text(
                                              genderText,
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  // Informasi Lainnya
                                  ...infoItems.entries.map(
                                    (entry) => Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 2),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 90,
                                            child: Text(
                                              entry.key,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w500),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              ': ${entry.value}',
                                              style: TextStyle(
                                                  color: Colors.grey.shade800),
                                              softWrap: true,
                                              overflow: TextOverflow.visible,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TambahPasienPage(),
            ),
          );

          if (result == true) {
            _fetchPasien(); // <-- refresh data
          }
        },
        backgroundColor: Colors.teal.shade800,
        icon: Icon(Icons.add),
        label: Text("TAMBAH"),
      ),
    );
  }
}
