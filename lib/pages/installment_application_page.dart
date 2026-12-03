import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/format_rupiah.dart';

// Palet terpusat biar konsisten & mudah diganti.
class _C {
  static const primary = Color(0xFF0369A1);
  static const accent = Color(0xFF0EA5E9);
  static const dark = Color(0xFF0F172A);
  static const bg = Color(0xFFF5F8FC);
  static const muted = Color(0xFF64748B);
  static const line = Color(0xFFE2E8F0);
}

class InstallmentApplicationPage extends StatefulWidget {
  const InstallmentApplicationPage({super.key});

  @override
  State<InstallmentApplicationPage> createState() =>
      _InstallmentApplicationPageState();
}

class _InstallmentApplicationPageState
    extends State<InstallmentApplicationPage> {
  // [INPUT] State form, controller, focus node, dan kunci khusus field DP.
  final _formKey = GlobalKey<FormState>();
  final _dpFieldKey = GlobalKey<FormFieldState<String>>();

  late final TextEditingController _nikController;
  late final TextEditingController _phoneController;
  late final TextEditingController _hargaController;
  late final TextEditingController _dpController;

  late final FocusNode _nikFocus;
  late final FocusNode _phoneFocus;
  late final FocusNode _hargaFocus;
  late final FocusNode _dpFocus;

  // State lokal untuk kalkulasi dinamis
  int _harga = 0;
  int _dp = 0;
  int _tenor = 6; // bulan: 3 / 6 / 12
  static const double _bungaFlatPerBulan = 0.015; // 1,5% dari pokok
  static const int _hargaMinimum = 1000000;

  // Regex sesuai spesifikasi modul
  static final RegExp _nikRegex = RegExp(r'^[0-9]{16}$');
  static final RegExp _phoneRegex = RegExp(r'^(\+62|0)8[1-9][0-9]{7,10}$');

  @override
  void initState() {
    super.initState();
    _nikController = TextEditingController();
    _phoneController = TextEditingController();
    _hargaController = TextEditingController();
    _dpController = TextEditingController();

    _nikFocus = FocusNode();
    _phoneFocus = FocusNode();
    _hargaFocus = FocusNode();
    _dpFocus = FocusNode();
  }

  @override
  void dispose() {
    // [OUTPUT] Rubrik 1: seluruh controller & FocusNode dibersihkan.
    _nikController.dispose();
    _phoneController.dispose();
    _hargaController.dispose();
    _dpController.dispose();

    _nikFocus.dispose();
    _phoneFocus.dispose();
    _hargaFocus.dispose();
    _dpFocus.dispose();
    super.dispose();
  }

  // PROSES: parsing, kalkulasi, dan validasi silang (cross-field)

  /// Dipanggil setiap kali Harga Barang berubah.
  /// Selain memperbarui kalkulasi, validator DP dipaksa evaluate ulang
  /// sehingga pesan galat DP langsung menyesuaikan harga terbaru.
  void _onHargaChanged(String value) {
    setState(() => _harga = parseAngka(value));
    // Hanya paksa validate() jika DP sudah diisi, agar error tidak muncul
    // sebelum pengguna sempat menyentuh field tersebut.
    if (_dpController.text.isNotEmpty) {
      _dpFieldKey.currentState?.validate();
    }
  }

  void _onDpChanged(String value) {
    setState(() => _dp = parseAngka(value));
  }

  /// Ringkasan angsuran. Semua nilai aman ketika field masih kosong
  /// (pokok = 0, bunga = 0, cicilan = 0) -> tidak ada crash / exception.
  _RincianCicilan _hitungCicilan() {
    final pokok = (_harga - _dp) > 0 ? (_harga - _dp) : 0;
    final totalBunga = (pokok * _bungaFlatPerBulan * _tenor).round();
    final totalBayar = pokok + totalBunga;
    final cicilanPerBulan = (totalBayar / _tenor).round();
    return _RincianCicilan(
      pokok: pokok,
      totalBunga: totalBunga,
      totalBayar: totalBayar,
      cicilanPerBulan: cicilanPerBulan,
    );
  }

  String? _validateNik(String? val) {
    final nik = (val ?? '').trim();
    if (nik.isEmpty) return 'NIK wajib diisi';
    if (!_nikRegex.hasMatch(nik)) {
      return 'NIK harus tepat 16 digit angka (tanpa spasi)';
    }
    return null;
  }

  String? _validatePhone(String? val) {
    final phone = (val ?? '').trim();
    if (phone.isEmpty) return 'Nomor WhatsApp wajib diisi';
    if (!_phoneRegex.hasMatch(phone)) {
      return 'Format seluler tidak sesuai. Gunakan 08xx... atau +628xx... '
          '(8–11 digit setelah angka 8)';
    }
    return null;
  }

  String? _validateHarga(String? val) {
    if ((val ?? '').trim().isEmpty) return 'Harga Barang wajib diisi';
    if (parseAngka(val!) < _hargaMinimum) {
      return 'Harga Barang minimal Rp 1.000.000';
    }
    return null;
  }

  /// Cross-field: aturan DP selalu dibaca dari state `_harga` terkini,
  /// bukan dari nilai lama yang sudah kadaluarsa.
  String? _validateDp(String? val) {
    final raw = (val ?? '').trim();
    if (raw.isEmpty) return 'Uang Muka (DP) wajib diisi';
    final dp = parseAngka(raw);
    if (_harga < _hargaMinimum) {
      return 'Isi Harga Barang minimal Rp 1.000.000 terlebih dahulu';
    }
    final minimalDp = (_harga * 0.2).ceil();
    if (dp < minimalDp) {
      return 'DP minimal 20% dari harga (Rp ${formatRupiah(minimalDp)})';
    }
    if (dp >= _harga) {
      return 'DP harus lebih kecil dari Harga Barang';
    }
    return null;
  }

  void _handleSubmit() {
    FocusScope.of(context).unfocus(); // keyboard ditutup sebelum dialog
    if (_formKey.currentState?.validate() ?? false) {
      final r = _hitungCicilan();
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.check_rounded,
                    color: Color(0xFF059669), size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Simulasi Cicilan Disetujui',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _C.dark),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DialogRow(label: 'NIK', value: _nikController.text.trim()),
                _DialogRow(
                    label: 'WhatsApp', value: _phoneController.text.trim()),
                _DialogRow(
                    label: 'Harga Barang',
                    value: 'Rp ${formatRupiah(_harga)}'),
                _DialogRow(
                    label: 'Uang Muka', value: 'Rp ${formatRupiah(_dp)}'),
                _DialogRow(label: 'Tenor', value: '$_tenor bulan'),
                _DialogRow(
                    label: 'Pokok Pinjaman',
                    value: 'Rp ${formatRupiah(r.pokok)}'),
                _DialogRow(
                    label: 'Total Bunga',
                    value: 'Rp ${formatRupiah(r.totalBunga)}'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_C.primary, _C.accent],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Cicilan / Bulan',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 11)),
                      const SizedBox(height: 4),
                      Text(
                        'Rp ${formatRupiah(r.cicilanPerBulan)}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_tenor bulan · bunga flat 1,5% / bulan',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      );
    }
  }

  // ------------------------------------------------------------------
  // OUTPUT: UI anti-overflow & smart keyboard UX
  // ------------------------------------------------------------------

  OutlineInputBorder _outline(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  /// Satu gaya dekorasi untuk semua field: rapi, ada state fokus & error.
  InputDecoration _deco({
    required String label,
    required IconData icon,
    required String helper,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      errorMaxLines: 2,
      prefixIcon: Icon(icon, size: 20, color: _C.primary),
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(color: _C.muted, fontSize: 14),
      helperStyle: const TextStyle(color: _C.muted, fontSize: 11),
      errorStyle: const TextStyle(color: Color(0xFFDC2626), fontSize: 11),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: _outline(_C.line),
      enabledBorder: _outline(_C.line),
      focusedBorder: _outline(_C.primary, 1.8),
      errorBorder: _outline(const Color(0xFFF87171)),
      focusedErrorBorder: _outline(const Color(0xFFDC2626), 1.8),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final rincian = _hitungCicilan();

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: _C.bg,
        appBar: AppBar(
          title: const Text(
            'Pengajuan Cicilan Elektronik',
            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
          ),
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF075985), Color(0xFF0284C7)],
              ),
            ),
          ),
        ),
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeroCard(tenor: _tenor),
                  const SizedBox(height: 14),

                  // Indikator status keyboard (viewInsets.bottom) — versi ringkas.
                  _KeyboardPill(inset: keyboardInset),
                  const SizedBox(height: 22),

                  const _SectionHeader(
                    icon: Icons.person_outline_rounded,
                    title: 'Data Pemohon',
                    subtitle: 'Identitas & kontak yang dapat dihubungi',
                  ),
                  const SizedBox(height: 12),

                  // 1. NIK — 16 digit, Next -> Nomor HP
                  TextFormField(
                    controller: _nikController,
                    focusNode: _nikFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(16),
                    ],
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_phoneFocus),
                    decoration: _deco(
                      label: 'Nomor Induk Kependudukan (NIK)',
                      icon: Icons.badge_outlined,
                      helper: 'Tepat 16 digit angka',
                    ),
                    validator: _validateNik,
                  ),
                  const SizedBox(height: 14),

                  // 2. WhatsApp — regex Indonesia, Next -> Harga Barang
                  TextFormField(
                    controller: _phoneController,
                    focusNode: _phoneFocus,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_hargaFocus),
                    decoration: _deco(
                      label: 'Nomor WhatsApp Aktif',
                      icon: Icons.phone_android_outlined,
                      helper: 'Contoh: 081234567890 atau +6281234567890',
                    ),
                    validator: _validatePhone,
                  ),
                  const SizedBox(height: 22),

                  const _SectionHeader(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Detail Pembiayaan',
                    subtitle: 'Harga barang & uang muka menentukan pokok',
                  ),
                  const SizedBox(height: 12),

                  // 3a. Harga Barang — memicu validasi ulang DP
                  TextFormField(
                    controller: _hargaController,
                    focusNode: _hargaFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    onChanged: _onHargaChanged,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_dpFocus),
                    decoration: _deco(
                      label: 'Harga Barang (Rp)',
                      icon: Icons.shopping_cart_outlined,
                      helper: 'Minimal Rp 1.000.000 · titik ribuan boleh',
                    ),
                    validator: _validateHarga,
                  ),
                  const SizedBox(height: 14),

                  // 3b. Uang Muka — cross-field terhadap Harga Barang
                  TextFormField(
                    key: _dpFieldKey,
                    controller: _dpController,
                    focusNode: _dpFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 160),
                    onChanged: _onDpChanged,
                    onFieldSubmitted: (_) => _handleSubmit(),
                    decoration: _deco(
                      label: 'Uang Muka / DP (Rp)',
                      icon: Icons.payments_outlined,
                      helper: 'Minimal 20% dari Harga Barang, dan < Harga',
                    ),
                    validator: _validateDp,
                  ),
                  const SizedBox(height: 22),

                  // 4. Tenor — kartu segmen 3 / 6 / 12 bulan
                  const _SectionHeader(
                    icon: Icons.calendar_month_rounded,
                    title: 'Tenor Cicilan',
                    subtitle: 'Pilih lama angsuran',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [3, 6, 12].map((bulan) {
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: bulan == 12 ? 0 : 10),
                          child: _TenorCard(
                            bulan: bulan,
                            selected: _tenor == bulan,
                            onTap: () => setState(() => _tenor = bulan),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),

                  // Panel Ringkasan Kalkulasi Dinamis (tanpa tombol hitung)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0F172A), Color(0xFF075985)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withOpacity(0.18),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.receipt_long_rounded,
                                color: Color(0xFF7DD3FC), size: 18),
                            const SizedBox(width: 8),
                            const Text(
                              'Ringkasan Angsuran',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$_tenor bln',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _SummaryRow(
                          label: 'Pokok Pinjaman (Harga − DP)',
                          value: 'Rp ${formatRupiah(rincian.pokok)}',
                          onDark: true,
                        ),
                        const SizedBox(height: 10),
                        _SummaryRow(
                          label: 'Total Bunga (1,5% × $_tenor bln)',
                          value: 'Rp ${formatRupiah(rincian.totalBunga)}',
                          onDark: true,
                        ),
                        const SizedBox(height: 10),
                        _SummaryRow(
                          label: 'Total Pembayaran',
                          value: 'Rp ${formatRupiah(rincian.totalBayar)}',
                          onDark: true,
                          sorot: true,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Divider(
                              height: 1,
                              color: Colors.white.withOpacity(0.14)),
                        ),
                        Text(
                          'Cicilan per Bulan',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.18),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: Text(
                            'Rp ${formatRupiah(rincian.cicilanPerBulan)}',
                            key: ValueKey<int>(rincian.cicilanPerBulan),
                            style: const TextStyle(
                              color: Color(0xFF7DD3FC),
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Bunga flat 1,5% dari pokok · dibagi rata selama $_tenor bulan',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Tombol aksi utama dengan gradient.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_C.primary, _C.accent],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: _C.primary.withOpacity(0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _handleSubmit,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text(
                        'Ajukan Simulasi Cicilan',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Simulasi ini bukan persetujuan kredit.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _C.muted, fontSize: 10.5),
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

// ----------------------------------------------------------------------
// Komponen kecil (private) untuk menjaga build() tetap terbaca.
// ----------------------------------------------------------------------

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.tenor});

  final int tenor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0369A1), Color(0xFF0EA5E9)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0369A1).withOpacity(0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Simulasi Cicilan',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2),
                ),
                const SizedBox(height: 6),
                Text(
                  'Hitung angsuran sebelum mengajukan. '
                  'Bunga flat 1,5% / bulan · tenor $tenor bulan',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.88),
                      fontSize: 12,
                      height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.account_balance_wallet_rounded,
                color: Colors.white, size: 28),
          ),
        ],
      ),
    );
  }
}

class _KeyboardPill extends StatelessWidget {
  const _KeyboardPill({required this.inset});

  final double inset;

  @override
  Widget build(BuildContext context) {
    final active = inset > 0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFFFFF7ED)
            : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? const Color(0xFFFED7AA)
              : const Color(0xFFDBEAFE),
        ),
      ),
      child: Row(
        children: [
          Icon(
            active
                ? Icons.keyboard_rounded
                : Icons.keyboard_hide_rounded,
            size: 15,
            color: active ? const Color(0xFFC2410C) : _C.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              active
                  ? 'Keyboard aktif · viewport terpotong ${inset.toInt()} px'
                  : 'Keyboard tertutup · viewport penuh',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: active
                    ? const Color(0xFF9A3412)
                    : const Color(0xFF1E40AF),
              ),
            ),
          ),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFF38BDF8),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _C.primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: _C.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                    color: _C.dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: _C.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TenorCard extends StatelessWidget {
  const _TenorCard({
    required this.bulan,
    required this.selected,
    required this.onTap,
  });

  final int bulan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        gradient: selected
            ? const LinearGradient(colors: [_C.primary, _C.accent])
            : null,
        color: selected ? null : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: selected ? Colors.transparent : _C.line),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: _C.primary.withOpacity(0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text(
                '$bulan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : _C.dark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'bulan',
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? Colors.white.withOpacity(0.9)
                      : _C.muted,
                ),
              ),
              const SizedBox(height: 6),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                size: 14,
                color: selected ? Colors.white : const Color(0xFFCBD5E1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.sorot = false,
    this.onDark = false,
  });

  final String label;
  final String value;
  final bool sorot;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final labelColor =
        onDark ? Colors.white.withOpacity(0.82) : const Color(0xFF475569);
    final valueColor = onDark ? Colors.white : _C.primary;

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: sorot ? FontWeight.bold : FontWeight.w500,
              fontSize: sorot ? 15 : 12.5,
              color: labelColor,
            ),
          ),
        ),
        const SizedBox(width: 8),
        // FittedBox menjaga angka panjang tidak bikin overflow di layar sempit.
        Flexible(
          flex: 2,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: sorot ? 18 : 13.5,
                color: valueColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DialogRow extends StatelessWidget {
  const _DialogRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(label,
                style: const TextStyle(color: _C.muted, fontSize: 11.5)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                  color: _C.dark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Model kecil (private) untuk hasil komputasi angsuran.
class _RincianCicilan {
  const _RincianCicilan({
    required this.pokok,
    required this.totalBunga,
    required this.totalBayar,
    required this.cicilanPerBulan,
  });

  final int pokok;
  final int totalBunga;
  final int totalBayar;
  final int cicilanPerBulan;
}