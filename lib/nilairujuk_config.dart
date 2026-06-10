import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class NilaiRujukPage extends StatefulWidget {
  const NilaiRujukPage({super.key});

  @override
  State<NilaiRujukPage> createState() => _NilaiRujukPageState();
}

class _NilaiRujukPageState extends State<NilaiRujukPage> {
  List nilaiList = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchNilaiRujuk();
  }

  Future<void> fetchNilaiRujuk() async {
    setState(() => isLoading = true);
    final response = await http.get(Uri.parse('https://kithadev.my.id/monting/api/list_nilai_rujuk'));
    final data = jsonDecode(response.body);
    if (data['status'] == 'success') {
      setState(() {
        nilaiList = data['data'];
        isLoading = false;
        print(nilaiList);
      });
    }
  }

  Future<void> deleteNilai(int id) async {
    final response = await http.post(
      Uri.parse('https://kithadev.my.id/monting/api/delete_nilai_rujuk'),
      body: {'nilai_rujuk_id': id.toString()},
    );
    final data = jsonDecode(response.body);
    if (data['status'] == 'success') {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'])));
      fetchNilaiRujuk();
    }
  }

  void showForm({Map? nilai}) {
    final isEdit = nilai != null;
    final usiaController = TextEditingController(text: isEdit ? nilai['usia_bulan'].toString() : '');
    final gender = ValueNotifier<String>(isEdit ? nilai['jenis_kelamin'] : 'L');
    final medianTbController = TextEditingController(text: isEdit ? nilai['median_tb'].toString() : '');
    final sdTbController = TextEditingController(text: isEdit ? nilai['sd_tb'].toString() : '');
    final medianBbController = TextEditingController(text: isEdit ? nilai['median_bb'].toString() : '');
    final sdBbController = TextEditingController(text: isEdit ? nilai['sd_bb'].toString() : '');


    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isEdit ? "Edit Nilai Rujuk" : "Tambah Nilai Rujuk"),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: usiaController,
                decoration: const InputDecoration(labelText: 'Usia (bulan)', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<String>(
                valueListenable: gender,
                builder: (_, value, __) => DropdownButtonFormField(
                  value: value,
                  items: const [
                    DropdownMenuItem(value: 'L', child: Text("Laki-laki")),
                    DropdownMenuItem(value: 'P', child: Text("Perempuan")),
                  ],
                  onChanged: (val) => gender.value = val!,
                  decoration: const InputDecoration(labelText: 'Jenis Kelamin', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: medianTbController,
                decoration: const InputDecoration(labelText: 'Median TB', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sdTbController,
                decoration: const InputDecoration(labelText: 'SD TB', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: medianBbController,
                decoration: const InputDecoration(labelText: 'Median BB', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sdBbController,
                decoration: const InputDecoration(labelText: 'SD BB', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              final url = isEdit
                  ? 'https://kithadev.my.id/monting/api/update_nilai_rujuk'
                  : 'https://kithadev.my.id/monting/api/insert_nilai_rujuk';

              final Map<String, String> body = {
                'usia_bulan': usiaController.text,
                'jenis_kelamin': gender.value,
                'median_tb': medianTbController.text,
                'sd_tb': sdTbController.text,
                'median_bb': medianBbController.text,
                'sd_bb': sdBbController.text,
              };

              if (isEdit) body['nilai_rujuk_id'] = nilai!['nilai_rujuk_zscore_id'].toString();

              final response = await http.post(Uri.parse(url), body: body);
              final data = jsonDecode(response.body);

              if (data['status'] == 'success') {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'])));
                fetchNilaiRujuk();
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'])));
              }
            },
            child: Text(isEdit ? "Simpan Perubahan" : "Tambah"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Data Nilai Rujuk")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showForm(),
        child: const Icon(Icons.add),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: nilaiList.length,
              itemBuilder: (context, index) {
                final item = nilaiList[index];
                  String genderLabel = item['jenis_kelamin'] == 'L' ? 'Laki-laki' : item['jenis_kelamin'] == 'P' ? 'Perempuan' : item['jenis_kelamin'];

                return  Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
    elevation: 4,
    shadowColor: Colors.black38,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Usia: ${item['usia_bulan']} bulan",
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Jenis Kelamin: $genderLabel",
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.teal),
                    onPressed: () => showForm(nilai: item),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () => deleteNilai(item['nilai_rujuk_zscore_id']),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.straighten, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "TB - Median: ${item['median_tb']}, SD: ${item['sd_tb']}",
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.monitor_weight, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "BB - Median: ${item['median_bb']}, SD: ${item['sd_bb']}",
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );;
              },
            ),
    );
  }
}
