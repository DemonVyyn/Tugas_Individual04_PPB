import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:praktikum_form_pertemuan7/main.dart';

void main() {
  testWidgets('Menu utama menampilkan dua luaran praktikum',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PraktikumFormApp());

    expect(find.textContaining('Lab Terbimbing'), findsOneWidget);
    expect(find.textContaining('Tugas Individual'), findsOneWidget);
  });

  testWidgets(
      'Halaman Tugas Individual terbuka dan kalkulasi berjalan real-time',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PraktikumFormApp());

    // Masuk ke halaman BAB 4.
    await tester.tap(find.textContaining('Tugas Individual'));
    await tester.pumpAndSettle();

    expect(find.text('Pengajuan Cicilan Elektronik'), findsOneWidget);
    expect(find.text('Harga Barang (Rp)'), findsOneWidget);
    expect(find.text('Uang Muka / DP (Rp)'), findsOneWidget);

    // Urutan TextFormField: 0 = NIK, 1 = WhatsApp, 2 = Harga, 3 = DP.
    await tester.enterText(find.byType(TextFormField).at(2), '3000000');
    await tester.enterText(find.byType(TextFormField).at(3), '600000');
    await tester.pump();

    // Pokok pinjaman = 3.000.000 - 600.000 = Rp 2.400.000,
    // dihitung tanpa tombol "hitung".
    expect(find.textContaining('Rp 2.400.000'), findsOneWidget);
  });
}
