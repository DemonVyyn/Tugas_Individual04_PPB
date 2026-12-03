import 'package:flutter/material.dart';

import 'pages/event_registration_page.dart';
import 'pages/installment_application_page.dart';

void main() => runApp(const PraktikumFormApp());

class PraktikumFormApp extends StatelessWidget {
  const PraktikumFormApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Praktikum 04 - Form & Local State',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF02569B)),
        useMaterial3: true,
      ),
      home: const MenuPage(),
    );
  }
}

/// Menu sederhana supaya dua luaran (Lab Terbimbing + Tugas Individual)
/// bisa didemonstrasikan dalam satu aplikasi / satu video.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Praktikum 04 · Form & Local State'),
        backgroundColor: const Color(0xFF02569B),
        foregroundColor: Colors.white,
      ),
      // ListView sendiri TIDAK diberi const: konstruktornya bukan const
      // (memakai SliverChildListDelegate di initializer). Yang di-const adalah
      // daftar children-nya, sehingga semua elemen di dalamnya otomatis const.
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Text(
            'Management Form & Local State Handling',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 6),
          Text(
            'Pendekatan Input – Proses – Output (IPO) · Flutter 3.x / Dart 3.x',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          SizedBox(height: 20),
          _MenuCard(
            nomor: 'BAB 3',
            judul: 'Lab Terbimbing',
            subjudul: 'Registrasi & Pemesanan Tiket Seminar\n'
                'Regex email · password strength · total harga real-time',
            halaman: EventRegistrationPage(),
            ikon: Icons.event_available_outlined,
          ),
          SizedBox(height: 12),
          _MenuCard(
            nomor: 'BAB 4',
            judul: 'Tugas Individual',
            subjudul: 'Pengajuan Cicilan Barang Elektronik\n'
                'NIK · WhatsApp · cross-field DP · bunga flat 1,5%/bulan',
            halaman: InstallmentApplicationPage(),
            ikon: Icons.credit_score_outlined,
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.nomor,
    required this.judul,
    required this.subjudul,
    required this.halaman,
    required this.ikon,
  });

  final String nomor;
  final String judul;
  final String subjudul;
  final Widget halaman;
  final IconData ikon;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE3F2FD),
          child: Icon(ikon, color: const Color(0xFF02569B)),
        ),
        title: Text('$nomor · $judul',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(subjudul),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => halaman),
        ),
      ),
    );
  }
}