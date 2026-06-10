import 'package:apmonting/tambah_recall_data.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ListRecallDataPage extends StatefulWidget {
  const ListRecallDataPage({super.key});

  @override
  State<ListRecallDataPage> createState() => _ListRecallDataPageState();
}

class _ListRecallDataPageState extends State<ListRecallDataPage> {
  List nutrisiList = [];
  List filteredList = [];
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchNutrisi();
  }

  Future<void> fetchNutrisi() async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/list_nutrisi');
    var request = http.MultipartRequest('POST', url);
    request.fields['cari'] = "";

    final response = await request.send();
    final res = await http.Response.fromStream(response);
    final data = jsonDecode(res.body);

    if (data['data'] != null) {
      setState(() {
        nutrisiList = data['data'];
        filteredList = nutrisiList;
      });
    }
  }

  void searchNutrisi(String query) {
    final results = nutrisiList.where((item) {
      final nama = item['nama_nutrisi'].toString().toLowerCase();
      return nama.contains(query.toLowerCase());
    }).toList();

    setState(() => filteredList = results);
  }

  Future<void> _hapusNutrisi(String nutrisiId) async {
  final url = Uri.parse('https://kithadev.my.id/monting/api/hapus_nutrisi');

  final response = await http.post(
    url,
    headers: {"Content-Type": "application/json"},
    body: jsonEncode({"nutrisi_id": nutrisiId}),
  );

  final data = jsonDecode(response.body);

  if (data['status'] == 'success') {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Data berhasil dihapus")),
    );
    fetchNutrisi();
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(data['error'] ?? "Gagal menghapus data")),
    );
  }
}


  Future<void> updateNutrisi(Map item, Map<String, dynamic> updatedData) async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/edit_nutrisi');

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "nutrisi_id": item['nutrisi_id'],
          ...updatedData,
        }),
      );

      final data = jsonDecode(response.body);

      if (data['status'] != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['status'])),
        );
        fetchNutrisi(); // refresh list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['error'] ?? 'Update gagal')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Terjadi kesalahan: $e")),
      );
    }
  }

  void showEditNutrisiForm(Map item) {
    final namaCtrl = TextEditingController(text: item['nama_nutrisi']);
    final satuanCtrl = TextEditingController(text: item['satuan']);
    final jumlahCtrl = TextEditingController(text: item['jumlah']);
    final energiCtrl = TextEditingController(text: item['energi_kal']);
    final proteinCtrl = TextEditingController(text: item['protein']);
    final lemakCtrl = TextEditingController(text: item['lemak_total']);
    final omega3Ctrl = TextEditingController(text: item['omega_3']);
    final omega6Ctrl = TextEditingController(text: item['omega_6']);
    final karboCtrl = TextEditingController(text: item['karbohidrat']);
    final seratCtrl = TextEditingController(text: item['serat']);
    final airCtrl = TextEditingController(text: item['air']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Edit Nutrisi",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildTextField("Nama Nutrisi", namaCtrl),
              _buildTextField("Satuan", satuanCtrl),
              _buildTextField("Jumlah", jumlahCtrl),
              _buildTextField("Energi (kkal)", energiCtrl),
              _buildTextField("Protein (g)", proteinCtrl),
              _buildTextField("Lemak Total (g)", lemakCtrl),
              _buildTextField("Omega 3 (g)", omega3Ctrl),
              _buildTextField("Omega 6 (g)", omega6Ctrl),
              _buildTextField("Karbohidrat (g)", karboCtrl),
              _buildTextField("Serat (g)", seratCtrl),
              _buildTextField("Air (g)", airCtrl),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  final updatedData = {
                    "nama_nutrisi": namaCtrl.text,
                    "satuan": satuanCtrl.text,
                    "jumlah": jumlahCtrl.text,
                    "energi_kal": energiCtrl.text,
                    "protein": proteinCtrl.text,
                    "lemak_total": lemakCtrl.text,
                    "omega_3": omega3Ctrl.text,
                    "omega_6": omega6Ctrl.text,
                    "karbohidrat": karboCtrl.text,
                    "serat": seratCtrl.text,
                    "air": airCtrl.text,
                  };

                  updateNutrisi(item, updatedData);
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.save),
                label: const Text("Simpan Perubahan"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2ecbbd),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[100],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Data Recall"),
        backgroundColor: const Color(0xFF2ecbbd),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 🔍 Search Bar
            TextField(
              controller: searchController,
              onChanged: searchNutrisi,
              decoration: InputDecoration(
                hintText: 'Cari jenis nutrisi...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 20),
              ),
            ),
            const SizedBox(height: 16),

            // 📋 List Data
     Expanded(
  child: filteredList.isEmpty
      ? const Center(child: Text("Tidak ada data"))
      : ListView.builder(
          itemCount: filteredList.length,
          itemBuilder: (context, index) {
            final item = filteredList[index];
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 3,
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF2ecbbd).withOpacity(0.1),
                  child: const Icon(Icons.fastfood, color: Color(0xFF2ecbbd)),
                ),
                title: Text(
                  item['nama_nutrisi'] ?? '',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  "${item['jumlah']} ${item['satuan']}",
                  style: const TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.grey),
                      onPressed: () => showEditNutrisiForm(item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text("Konfirmasi Hapus"),
                            content: const Text(
                                "Apakah Anda yakin ingin menghapus data nutrisi ini?"),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(ctx).pop(false),
                                child: const Text("Batal"),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () =>
                                    Navigator.of(ctx).pop(true),
                                child: const Text("Hapus"),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          _hapusNutrisi(item['nutrisi_id']);
                        }
                      },
                    ),
                  ],
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          label: Text("${item['energi_kal']} kkal"),
                          backgroundColor: Colors.orange.shade50,
                          labelStyle: const TextStyle(color: Colors.orange),
                          avatar: const Icon(Icons.local_fire_department,
                              color: Colors.orange, size: 18),
                        ),
                        Chip(
                          label: Text("Protein: ${item['protein']} g"),
                          backgroundColor: Colors.blue.shade50,
                          labelStyle: const TextStyle(color: Colors.blue),
                          avatar: const Icon(Icons.fitness_center,
                              color: Colors.blue, size: 18),
                        ),
                        Chip(
                          label: Text("Lemak: ${item['lemak_total']} g"),
                          backgroundColor: Colors.pink.shade50,
                          labelStyle: const TextStyle(color: Colors.pink),
                          avatar: const Icon(Icons.opacity,
                              color: Colors.pink, size: 18),
                        ),
                        Chip(
                          label: Text("Omega 3: ${item['omega_3']} g"),
                          backgroundColor: Colors.cyan.shade50,
                          labelStyle: const TextStyle(color: Colors.cyan),
                          avatar: const Icon(Icons.water_drop,
                              color: Colors.cyan, size: 18),
                        ),
                        Chip(
                          label: Text("Omega 6: ${item['omega_6']} g"),
                          backgroundColor: Colors.indigo.shade50,
                          labelStyle: const TextStyle(color: Colors.indigo),
                          avatar: const Icon(Icons.blur_on,
                              color: Colors.indigo, size: 18),
                        ),
                        Chip(
                          label: Text("Karbo: ${item['karbohidrat']} g"),
                          backgroundColor: Colors.green.shade50,
                          labelStyle: const TextStyle(color: Colors.green),
                          avatar: const Icon(Icons.grain,
                              color: Colors.green, size: 18),
                        ),
                        Chip(
                          label: Text("Serat: ${item['serat']} g"),
                          backgroundColor: Colors.brown.shade50,
                          labelStyle: const TextStyle(color: Colors.brown),
                          avatar: const Icon(Icons.density_small,
                              color: Colors.brown, size: 18),
                        ),
                        Chip(
                          label: Text("Air: ${item['air']} ml"),
                          backgroundColor: Colors.lightBlue.shade50,
                          labelStyle:
                              const TextStyle(color: Colors.lightBlue),
                          avatar: const Icon(Icons.water,
                              color: Colors.lightBlue, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
),

          ],
        ),
      ),
        // ➕ Floating Action Button Modern
      floatingActionButton: ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const InputJenisMakananPage()),
          );
        },
        icon: const Icon(Icons.add, size: 20),
        label: const Text("Tambah Data"),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2ecbbd),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 5,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}


