/// Memformat angka menjadi string Rupiah berpemisah ribuan.
/// Contoh: 125000 -> "125.000", 1500000 -> "1.500.000".
/// Sengaja dibuat manual agar proyek tidak membutuhkan package `intl`.
String formatRupiah(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  final formatted = buffer.toString();
  return value < 0 ? '-$formatted' : formatted;
}

/// Parsing aman: menerima "1500000" maupun "1.500.000".
/// Mengembalikan 0 saat kosong / tidak valid sehingga kalkulasi tidak pernah crash.
int parseAngka(String value) {
  final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
  return int.tryParse(cleaned) ?? 0;
}
