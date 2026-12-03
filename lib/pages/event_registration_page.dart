
import 'package:flutter/material.dart';

class EventRegistrationPage extends StatefulWidget {
  const EventRegistrationPage({super.key});

  @override
  State<EventRegistrationPage> createState() =>
      _EventRegistrationPageState();
}

class _EventRegistrationPageState extends State<EventRegistrationPage> {
  // [INPUT] Deklarasi FormState, Controller, dan FocusNode
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _qtyController;

  late final FocusNode _nameFocus;
  late final FocusNode _emailFocus;
  late final FocusNode _passwordFocus;
  late final FocusNode _qtyFocus;

  // State lokal untuk validasi password & kalkulasi dinamis
  double _passwordStrength = 0.0;
  String _strengthText = 'Belum diisi';
  Color _strengthColor = Colors.grey;

  bool _obscurePassword = true;
  int _ticketQty = 1;

  final int _ticketPrice = 125000;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _qtyController = TextEditingController(text: '1');

    _nameFocus = FocusNode();
    _emailFocus = FocusNode();
    _passwordFocus = FocusNode();
    _qtyFocus = FocusNode();
  }

  @override
  void dispose() {
    // [OUTPUT] Melepas resource agar tidak terjadi memory leak
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _qtyController.dispose();

    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _qtyFocus.dispose();

    super.dispose();
  }

  // [PROSES] Evaluasi kekuatan password secara real-time
  void _evaluatePassword(String value) {
    double score = 0.0;

    if (value.length >= 8) score += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(value)) score += 0.25;
    if (RegExp(r'[0-9]').hasMatch(value)) score += 0.25;
    if (RegExp(r'[!@#\$&*~%^()_+=\-]').hasMatch(value)) {
      score += 0.25;
    }

    setState(() {
      _passwordStrength = score;

      if (value.isEmpty) {
        _strengthText = 'Belum diisi';
        _strengthColor = Colors.grey;
      } else if (score <= 0.25) {
        _strengthText = 'Sangat Lemah';
        _strengthColor = Colors.red;
      } else if (score <= 0.50) {
        _strengthText = 'Lemah';
        _strengthColor = Colors.orange;
      } else if (score == 0.75) {
        _strengthText = 'Sedang (Tambahkan simbol/angka)';
        _strengthColor = Colors.amber.shade700;
      } else {
        _strengthText = 'Kuat (Memenuhi standar)';
        _strengthColor = Colors.green;
      }
    });
  }

  // [PROSES] Kalkulasi total pembayaran secara instan
  void _updateQuantity(String value) {
    final parsed = int.tryParse(value) ?? 0;

    setState(() {
      _ticketQty = parsed;
    });
  }

  // [PROSES & OUTPUT] Validasi akhir saat tombol Submit ditekan
  void _handleFormSubmit() {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState?.validate() ?? false) {
      final totalBayar = _ticketQty * _ticketPrice;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Registrasi Berhasil'),
          content: Text(
            'Peserta: ${_nameController.text.trim()}\n'
            'Email: ${_emailController.text.trim()}\n'
            'Jumlah Tiket: $_ticketQty\n'
            'Total Bayar: Rp $totalBayar',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardInset =
        MediaQuery.of(context).viewInsets.bottom;

    final int totalHarga = _ticketQty * _ticketPrice;

    return GestureDetector(
      // [PROSES] Menutup keyboard saat pengguna tap di luar input
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Registrasi & Pemesanan Tiket'),
          backgroundColor: const Color(0xFF02569B),
          foregroundColor: Colors.white,
        ),
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Indikator Dinamis Status Keyboard
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: keyboardInset > 0
                          ? Colors.amber.shade100
                          : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      keyboardInset > 0
                          ? 'Keyboard Aktif (Viewport terpotong ${keyboardInset.toInt()} px)'
                          : 'Keyboard Tertutup (Viewport penuh)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 1. Field Nama Lengkap
                  TextFormField(
                    controller: _nameController,
                    focusNode: _nameFocus,
                    textInputAction: TextInputAction.next,
                    autovalidateMode:
                        AutovalidateMode.onUserInteraction,
                    scrollPadding:
                        const EdgeInsets.only(bottom: 130),
                    onFieldSubmitted: (_) {
                      FocusScope.of(context)
                          .requestFocus(_emailFocus);
                    },
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap Peserta',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama lengkap wajib diisi';
                      }

                      if (val.trim().length < 3) {
                        return 'Nama minimal 3 karakter';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // 2. Field Email dengan Regex
                  TextFormField(
                    controller: _emailController,
                    focusNode: _emailFocus,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autovalidateMode:
                        AutovalidateMode.onUserInteraction,
                    scrollPadding:
                        const EdgeInsets.only(bottom: 130),
                    onFieldSubmitted: (_) {
                      FocusScope.of(context)
                          .requestFocus(_passwordFocus);
                    },
                    decoration: const InputDecoration(
                      labelText: 'Alamat Email Aktif',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Email wajib diisi';
                      }

                      final emailRegex = RegExp(
                        r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                      );

                      if (!emailRegex.hasMatch(val.trim())) {
                        return 'Format email tidak valid '
                            '(contoh: nama@domain.com)';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // 3. Field Password + Strength Meter
                  TextFormField(
                    controller: _passwordController,
                    focusNode: _passwordFocus,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
                    autovalidateMode:
                        AutovalidateMode.onUserInteraction,
                    scrollPadding:
                        const EdgeInsets.only(bottom: 130),
                    onChanged: _evaluatePassword,
                    onFieldSubmitted: (_) {
                      FocusScope.of(context)
                          .requestFocus(_qtyFocus);
                    },
                    decoration: InputDecoration(
                      labelText: 'Kata Sandi Akun',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword =
                                !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Kata sandi wajib diisi';
                      }

                      if (_passwordStrength < 1.0) {
                        return 'Wajib min. 8 karakter, huruf '
                            'kapital, angka & simbol';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 8),

                  LinearProgressIndicator(
                    value: _passwordStrength,
                    minHeight: 6,
                    backgroundColor: Colors.grey.shade200,
                    color: _strengthColor,
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'Kekuatan Sandi: $_strengthText',
                    style: TextStyle(
                      fontSize: 12,
                      color: _strengthColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. Field Kuantitas Tiket (Kalkulasi Real-Time)
                  TextFormField(
                    controller: _qtyController,
                    focusNode: _qtyFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autovalidateMode:
                        AutovalidateMode.onUserInteraction,
                    scrollPadding:
                        const EdgeInsets.only(bottom: 150),
                    onChanged: _updateQuantity,
                    onFieldSubmitted: (_) => _handleFormSubmit(),
                    decoration: const InputDecoration(
                      labelText: 'Jumlah Tiket (Rp 125.000 / tiket)',
                      prefixIcon: Icon(
                        Icons.confirmation_number_outlined,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      final qty = int.tryParse(val ?? '');

                      if (qty == null || qty < 1) {
                        return 'Minimal pembelian 1 tiket';
                      }

                      if (qty > 10) {
                        return 'Maksimal 10 tiket per transaksi';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  // Panel Ringkasan Kalkulasi Dinamis
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Pembayaran:',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Rp $totalHarga',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF02569B),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Tombol Submit
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF02569B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                    ),
                    onPressed: _handleFormSubmit,
                    child: const Text(
                      'Proses Registrasi & Pembayaran',
                      style: TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
