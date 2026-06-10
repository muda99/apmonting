import 'dart:convert';
import 'package:apmonting/tambah_user.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ListUserPage extends StatefulWidget {
  const ListUserPage({super.key});

  @override
  State<ListUserPage> createState() => _ListUserPageState();
}

class _ListUserPageState extends State<ListUserPage> {
  List userList = [];
  List filteredList = [];
  String searchKeyword = '';
  String selectedLevel = '';
  final levelOptions = ['o', 'p', 'a']; // WALI, PETUGAS, PENGAWAS

  @override
  void initState() {
    super.initState();
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    final url = Uri.parse('https://kithadev.my.id/monting/api/list_user');
    var request = http.MultipartRequest('POST', url);
    request.fields['nama'] = searchKeyword;
    request.fields['level'] = selectedLevel;

    final response = await request.send();
    final res = await http.Response.fromStream(response);
    final data = jsonDecode(res.body);

    if (data['data'] != null) {
      setState(() {
        userList = data['data'];
        filteredList = userList;
      });
    }
  }

  void filterLevel(String level) {
    setState(() {
      selectedLevel = level;
      fetchUsers();
    });
  }

  Widget buildUserCard(user) {
    return InkWell(
 onTap: () async {
  final url = Uri.parse("https://kithadev.my.id/monting/api/user_profil");
  final response = await http.post(url, body: {
    "user_id": user['user_id'].toString(),
  });

  final data = jsonDecode(response.body);
  if (data['status'] == 'success') {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TambahUserPage(
          isEdit: true,
          userData: data['data'], // ini sudah detail dari API
        ),
      ),
    ).then((_) => fetchUsers()); // refresh setelah balik
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(data['message'] ?? "Gagal ambil detail user")),
    );
  }
},

      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(user['nama_lengkap'],
                      style:
                          const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(
                    levelText(user['level']),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text("Username : ${user['username']}"),
              Text("No Hp     : ${user['no_hp']}"),
            ],
          ),
        ),
      ),
    );
  }

  String levelText(String level) {
    switch (level) {
      case 'o':
        return 'WALI';
      case 'a':
        return 'PETUGAS';
      case 'p':
        return 'PENGAWAS';
      default:
        return '-';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Data User")),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Cari User',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (val) {
                setState(() => searchKeyword = val);
                fetchUsers();
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildLevelChip("WALI", "o"),
              _buildLevelChip("PETUGAS", "a"),
              _buildLevelChip("PENGAWAS", "p"),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: filteredList.length,
              itemBuilder: (context, index) =>
                  buildUserCard(filteredList[index]),
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF00695C),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TambahUserPage()),
          ).then((_) => fetchUsers());
        },
        label: const Text('+ TAMBAH'),
      ),
    );
  }

  Widget _buildLevelChip(String label, String levelValue) {
    final isSelected = selectedLevel == levelValue;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => filterLevel(levelValue),
      selectedColor: Colors.teal,
    );
  }
}
