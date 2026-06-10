import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class SearchPasienBottomSheet extends StatefulWidget {
  final Function(Map pasien) onSelected;

  const SearchPasienBottomSheet({super.key, required this.onSelected});

  @override
  State<SearchPasienBottomSheet> createState() => _SearchPasienBottomSheetState();
}

class _SearchPasienBottomSheetState extends State<SearchPasienBottomSheet> {
  List pasienList = [];
  bool isLoading = false;
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchPasien("");
  }

  Future<void> _fetchPasien(String nama) async {
    setState(() => isLoading = true);
    final url = Uri.parse('https://kithadev.my.id/monting/api/list_pasien');
    var request = http.MultipartRequest('POST', url);
    request.fields['nama'] = nama;

    try {
      final response = await request.send();
      final res = await http.Response.fromStream(response);
      final data = jsonDecode(res.body);

      if (data['status'] == 'success') {
        setState(() {
          pasienList = data['data'];
        });
      }
    } catch (_) {
      pasienList = [];
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(16),
        height: 400,
        child: Column(
          children: [
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Cari nama pasien...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => _fetchPasien(searchController.text),
                ),
              ),
              onSubmitted: (value) => _fetchPasien(value),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : pasienList.isEmpty
                      ? const Center(child: Text('Pasien tidak ditemukan.'))
                      : ListView.builder(
                          itemCount: pasienList.length,
                          itemBuilder: (context, index) {
                            final pasien = pasienList[index];
                            return ListTile(
                              title: Text(pasien['nama']),
                              subtitle: Text('Lahir: ${pasien['tanggal_lahir']}'),
                              onTap: () => widget.onSelected(pasien),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
