import 'package:flutter/material.dart';

// ==========================================
// IMPORT HALAMAN UTAMA SMARTKASIR
// ==========================================

// Tab 0: Beranda dan katalog produk
import 'dashboard_page.dart';

// Tab 1: Transaksi Kasir POS
import 'transaksi_pos_page.dart';

// Tab 2: Riwayat penjualan dan laporan omzet
import 'riwayat_transaksi_page.dart';

// Tab 3: Profil toko dan pengelolaan staf
import 'profil_toko_page.dart';

// ==========================================
// NAVIGASI UTAMA SMARTKASIR
// PRAKTIKUM MOBILE PROGRAMMING MINGGU 14
// ==========================================

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  // Menyimpan indeks menu yang sedang aktif
  int _currentIndex = 0;

  // ==========================================
  // DAFTAR 4 HALAMAN UTAMA
  // ==========================================

  final List<Widget> _pages = [
    // Indeks 0: Beranda
    const DashboardPage(),

    // Indeks 1: Kasir POS
    const TransaksiPosPage(),

    // Indeks 2: Riwayat Transaksi
    const RiwayatTransaksiPage(),

    // Indeks 3: Profil Toko
    const ProfilTokoPage(),
  ];

  // ==========================================
  // MEMBANGUN ANTARMUKA NAVIGASI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F5FF),

      // Menampilkan halaman sesuai tab yang dipilih
      body: _pages[_currentIndex],

      // ========================================
      // BOTTOM NAVIGATION BAR
      // ========================================
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),

        child: BottomNavigationBar(
          // Indeks menu aktif
          currentIndex: _currentIndex,

          // Perpindahan antarhalaman
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },

          // Menampilkan seluruh 4 menu secara tetap
          type: BottomNavigationBarType.fixed,

          backgroundColor: Colors.white,

          // Warna menu aktif
          selectedItemColor: const Color(0xFF1E3A8A),

          // Warna menu tidak aktif
          unselectedItemColor: Colors.grey.shade500,

          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),

          unselectedLabelStyle: const TextStyle(fontSize: 10),

          // ======================================
          // 4 MENU UTAMA SMARTKASIR
          // ======================================
          items: const [
            // Menu 1: Beranda
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront),
              label: 'Beranda',
            ),

            // Menu 2: Kasir POS
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_outlined),
              activeIcon: Icon(Icons.shopping_cart),
              label: 'Kasir',
            ),

            // Menu 3: Riwayat Transaksi
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Riwayat',
            ),

            // Menu 4: Profil Toko
            BottomNavigationBarItem(
              icon: Icon(Icons.store_outlined),
              activeIcon: Icon(Icons.store),
              label: 'Toko',
            ),
          ],
        ),
      ),
    );
  }
}
