import 'package:apmonting/data_gizi.dart';
import 'package:apmonting/data_gizi2.dart';
import 'package:apmonting/data_zscore.dart';
import 'package:apmonting/deteksi_nutrisi_screen.dart';
import 'package:apmonting/list_pasien.dart';
import 'package:apmonting/list_recall_data.dart';
import 'package:apmonting/list_user.dart';
import 'package:apmonting/nilairujuk_config.dart';
import 'package:apmonting/stunting_detection_screen.dart';
import 'package:apmonting/tambah_pasien.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  String? akses;
  Future<void> _loadAkses() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      akses = prefs.getString('level');
    });
  }

  final List<String> artikelList = [
    "Stunting adalah kondisi gagal tumbuh pada anak akibat kekurangan gizi kronis",
    "Stunting adalah kondisi gagal tumbuh pada anak akibat kekurangan gizi kronis",
    // Bisa ditambahkan artikel lainnya di sini
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
    });
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _loadAkses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 16),
          decoration: const BoxDecoration(
            color: Color(0xFF93F6F1),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.person, color: Colors.teal),
              ),
              const SizedBox(width: 12),
              const Text('APMONTING',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              // IconButton(
              //   icon: const Icon(Icons.search),
              //   onPressed: () {},
              // ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          const SizedBox(height: 12),
          _sectionHeader("ARTIKEL"),
          const SizedBox(height: 8),
          _artikelSlider(),
          const SizedBox(height: 6),
          _pageIndicator(),
          const SizedBox(height: 20),
          _sectionHeader("PELAYANAN"),
          const SizedBox(height: 12),
          if (akses != 'p')
            GridView.count(
              shrinkWrap:
                  true, // biar bisa dipakai dalam Column/SingleChildScrollView
              physics:
                  const NeverScrollableScrollPhysics(), // nonaktif scroll internal
              crossAxisCount: 3, // jumlah kolom
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _menuButton(Icons.child_care, "DATA ANAK", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ListDataPasien()),
                  );
                }),
                _menuButton(Icons.medical_information, "LAPORAN GIZI", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => DataGizi()),
                  );
                }),
                _menuButton(Icons.medication_sharp, "LAPORAN Z-SCORE", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => DataZScore()),
                  );
                }),
                _menuButton(Icons.history, "DATA RECALL", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ListRecallDataPage()),
                  );
                }),
                _menuButton(Icons.format_list_numbered, "NILAI RUJUK", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NilaiRujukPage()),
                  );
                }),
                _menuButton(Icons.people_alt_outlined, "DATA USER", () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ListUserPage()),
                  );
                }),
              ],
            ),
          const SizedBox(height: 20),
          if (akses != 'p') _sectionHeader("DETEKSI"),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              if (akses != 'p')
                _imageMenu("assets/images/logo.png", "KLIK DETEKSI\nSTUNTING",
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => StuntingDetectionScreen()),
                  );
                }),
              if (akses != 'p')
                _imageMenu("assets/images/logo.png", "KLIK DETEKSI\nNUTRISI",
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => DeteksiNutrisiPage()),
                  );
                }),
              if (akses == 'p')
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: _menuButton(Icons.medical_information, "LAPORAN GIZI",
                      () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DataGizi()),
                    );
                  }),
                ),
              if (akses == 'p')
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: _menuButton(Icons.medication_sharp, "LAPORAN Z-SCORE",
                      () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DataZScore()),
                    );
                  }),
                ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.black87)),
        // const Text("all", style: TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _artikelSlider() {
    return SizedBox(
      height: 110,
      child: PageView.builder(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        itemCount: artikelList.length,
        itemBuilder: (context, index) {
          return Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Center(
              child: Text(
                artikelList[index],
                style: const TextStyle(fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _pageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        artikelList.length,
        (index) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: _currentPage == index ? Colors.teal : Colors.grey.shade300,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  Widget _menuButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.teal, size: 28),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _imageMenu(String imagePath, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        height: 110,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(imagePath, height: 40),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
