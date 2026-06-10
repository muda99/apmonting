import 'package:apmonting/medical_record_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  int _selectedIndex = 0;
  String? akses; // level user

  @override
  void initState() {
    super.initState();
    _loadAkses();
  }

  Future<void> _loadAkses() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      akses = prefs.getString('level');
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Default: semua screen
    List<Widget> screens = [
      const HomeScreen(),
      const MedicalRecordScreen(),
      const ProfileScreen(),
    ];

    List<BottomNavigationBarItem> navItems = const [
      BottomNavigationBarItem(icon: Icon(Icons.home), label: 'BERANDA'),
      BottomNavigationBarItem(icon: Icon(Icons.folder_shared), label: 'REKAM MEDIS'),
      BottomNavigationBarItem(icon: Icon(Icons.person), label: 'PROFIL'),
    ];

    // Jika level == "o" → hanya 2 menu (BERANDA & PROFIL)
    if (akses == "o") {
      screens = [
        const MedicalRecordScreen(),
        const ProfileScreen(),
      ];

      navItems = const [
        BottomNavigationBarItem(icon: Icon(Icons.folder_shared), label: 'REKAM MEDIS'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'PROFIL'),
      ];

      // reset index kalau sebelumnya >1 (biar tidak error)
      if (_selectedIndex >= screens.length) {
        _selectedIndex = 0;
      }
    }

    // Jika akses belum diload → tampilkan loading
    if (akses == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.teal.shade700,
        unselectedItemColor: Colors.grey,
        items: navItems,
      ),
    );
  }
}
