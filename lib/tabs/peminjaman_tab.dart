import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';
import '../utils/formatters.dart';
import '../widgets/responsive_layout.dart';

class PeminjamanTab extends StatefulWidget {
  const PeminjamanTab({super.key});
  @override
  State<PeminjamanTab> createState() => _PeminjamanTabState();
}

class _PeminjamanTabState extends State<PeminjamanTab> {
  final _formKey = GlobalKey<FormState>();
  final _peminjamCtrl = TextEditingController();
  final _kegiatanCtrl = TextEditingController();
  final _jaminanCtrl = TextEditingController();
  final _minusCtrl = TextEditingController(text: 'Mulus / Aman');
  final _searchCtrl = TextEditingController();
  int? _selectedItemId;
  Uint8List? _fotoKtpBytes;
  DateTime _tglKembaliRencana = DateTime.now().add(const Duration(days: 3));

  @override
  void dispose() {
    _peminjamCtrl.dispose();
    _kegiatanCtrl.dispose();
    _jaminanCtrl.dispose();
    _minusCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showPickFotoOptions() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF18181B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Pilih Sumber Foto Jaminan / KTP',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 12),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: isDark
                      ? const Color(0xFF10B981).withValues(alpha: 0.15)
                      : const Color(0xFFCCFBF1),
                  child: Icon(Icons.camera_alt,
                      color: isDark
                          ? const Color(0xFF34D399)
                          : const Color(0xFF0F766E)),
                ),
                title: const Text('Foto Langsung dengan Kamera'),
                subtitle: const Text('Ambil foto KTP / identitas secara langsung'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: isDark
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.15)
                      : const Color(0xFFFEF3C7),
                  child: Icon(Icons.photo_library,
                      color: isDark
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFFD97706)),
                ),
                title: const Text('Pilih dari Galeri'),
                subtitle: const Text('Unggah gambar yang sudah tersimpan'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;
    final picker = ImagePicker();
    final img = await picker.pickImage(
      source: source,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (img != null) {
      final bytes = await img.readAsBytes();
      setState(() => _fotoKtpBytes = bytes);
    }
  }

  Future<void> _pickTanggalKembali() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _tglKembaliRencana,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _tglKembaliRencana = picked);
  }

  void _previewRemoteKtp(String url, String namaPeminjam) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: isDark ? const Color(0xFF18181B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Jaminan: $namaPeminjam',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(16)),
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) => progress == null
                      ? child
                      : const Padding(
                          padding: EdgeInsets.all(40),
                          child: CircularProgressIndicator(),
                        ),
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Gagal memuat foto jaminan.'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit(AppState state) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedItemId == null) {
      _snack('Pilih alat terlebih dahulu');
      return;
    }

    final isAdmin = state.isAdmin;
    _snack(isAdmin ? 'Memproses peminjaman...' : 'Mengirim pengajuan...');

    String? fotoUrl;
    if (_fotoKtpBytes != null) fotoUrl = await state.uploadKtp(_fotoKtpBytes!);

    if (isAdmin) {
      await state.createLoan({
        'item_id': _selectedItemId,
        'nama_peminjam': _peminjamCtrl.text.trim(),
        'kegiatan': _kegiatanCtrl.text.trim(),
        'jaminan_sekret': _jaminanCtrl.text.trim(),
        'foto_ktp': fotoUrl,
        'minus_awal': _minusCtrl.text.trim(),
        'petugas_penerima': state.autoPetugasName,
        'tgl_pinjam': DateTime.now().toIso8601String(),
        'tgl_kembali_rencana': _tglKembaliRencana.toIso8601String(),
        'status': 'Dipinjam',
      });
      _snack('Peminjaman berhasil dicatat!');
    } else {
      await state.requestLoan({
        'item_id': _selectedItemId,
        'nama_peminjam': state.autoPetugasName,
        'kegiatan': _kegiatanCtrl.text.trim(),
        'jaminan_sekret': _jaminanCtrl.text.trim(),
        'foto_ktp': fotoUrl,
        'minus_awal': _minusCtrl.text.trim(),
        'petugas_penerima': 'Menunggu ACC Logistik',
        'tgl_pinjam': DateTime.now().toIso8601String(),
        'tgl_kembali_rencana': _tglKembaliRencana.toIso8601String(),
      });
      _snack('Pengajuan terkirim! Menunggu ACC dari Divisi Logistik.');
    }

    _formKey.currentState!.reset();
    _peminjamCtrl.clear();
    _kegiatanCtrl.clear();
    _jaminanCtrl.clear();
    _minusCtrl.text = 'Mulus / Aman';
    setState(() {
      _fotoKtpBytes = null;
      _selectedItemId = null;
      _tglKembaliRencana = DateTime.now().add(const Duration(days: 3));
    });
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isAdmin = state.isAdmin;
    final available = state.items.where((i) => i.isTersedia).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final surfaceColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    final titleColor =
        isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);
    final mutedColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);
    final accentTeal =
        isDark ? const Color(0xFF34D399) : const Color(0xFF0F766E);

    final formSection = Card(
      color: surfaceColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    isAdmin
                        ? Icons.assignment_turned_in
                        : Icons.send_to_mobile,
                    color: accentTeal,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isAdmin
                        ? 'Form Peminjaman Alat (Logistik)'
                        : 'Ajukan Peminjaman Alat Divisi',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: titleColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: _selectedItemId,
                dropdownColor: surfaceColor,
                style: TextStyle(color: titleColor, fontSize: 13),
                decoration: const InputDecoration(
                    labelText: 'Pilih Alat (Stok Tersedia)', isDense: true),
                items: available
                    .map((i) => DropdownMenuItem(
                        value: i.id,
                        child: Text(
                            '${i.kodeBarang} - ${i.namaBarang} (Sisa: ${i.stokTersedia})',
                            overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedItemId = v),
              ),
              const SizedBox(height: 10),
              TextFormField(
                initialValue: state.autoPetugasName,
                readOnly: true,
                style: TextStyle(color: titleColor, fontSize: 13),
                decoration: InputDecoration(
                  labelText: isAdmin
                      ? 'Petugas Logistik (Otomatis)'
                      : 'Pemohon / Divisi (Otomatis)',
                  prefixIcon:
                      Icon(Icons.verified_user, size: 18, color: accentTeal),
                  fillColor: isDark
                      ? const Color(0xFF10B981).withValues(alpha: 0.1)
                      : const Color(0xFFCCFBF1).withValues(alpha: 0.4),
                  isDense: true,
                ),
              ),
              if (isAdmin) ...[
                const SizedBox(height: 10),
                TextFormField(
                    controller: _peminjamCtrl,
                    style: TextStyle(color: titleColor, fontSize: 13),
                    decoration: const InputDecoration(
                        labelText: 'Nama Peminjam', isDense: true),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Wajib diisi' : null),
              ],
              const SizedBox(height: 10),
              TextFormField(
                  controller: _kegiatanCtrl,
                  style: TextStyle(color: titleColor, fontSize: 13),
                  decoration: const InputDecoration(
                      labelText: 'Tujuan / Kegiatan', isDense: true),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Wajib diisi' : null),
              const SizedBox(height: 10),
              InkWell(
                onTap: _pickTanggalKembali,
                borderRadius: BorderRadius.circular(10),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Rencana Tanggal Pengembalian',
                    prefixIcon: Icon(Icons.event_available,
                        size: 18, color: accentTeal),
                    isDense: true,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormat('EEEE, dd MMM yyyy', 'id_ID')
                            .format(_tglKembaliRencana),
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: titleColor),
                      ),
                      Text('Ubah',
                          style: TextStyle(
                              color: accentTeal,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                  controller: _jaminanCtrl,
                  style: TextStyle(color: titleColor, fontSize: 13),
                  decoration: const InputDecoration(
                      labelText: 'Jaminan (KTP / KTM / Inventaris)',
                      isDense: true),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Wajib diisi' : null),
              const SizedBox(height: 10),
              TextFormField(
                  controller: _minusCtrl,
                  style: TextStyle(color: titleColor, fontSize: 13),
                  decoration: const InputDecoration(
                      labelText: 'Catatan Kondisi Awal', isDense: true)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: titleColor,
                  side: BorderSide(color: borderColor),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _showPickFotoOptions,
                icon: Icon(Icons.camera_alt, size: 18, color: mutedColor),
                label: Text(
                  _fotoKtpBytes == null
                      ? 'Foto Langsung / Upload KTP Jaminan'
                      : 'Foto KTP Terpilih ✓',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              if (_fotoKtpBytes != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Stack(
                    alignment: Alignment.topRight,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(_fotoKtpBytes!,
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover),
                      ),
                      IconButton(
                        icon: const CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.black87,
                          child:
                              Icon(Icons.close, size: 16, color: Colors.white),
                        ),
                        onPressed: () => setState(() => _fotoKtpBytes = null),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => _submit(state),
                style: ElevatedButton.styleFrom(
                    backgroundColor: isAdmin
                        ? const Color(0xFF0F766E)
                        : const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                child: Text(
                  isAdmin
                      ? 'Proses & Serahkan Alat'
                      : 'Kirim Pengajuan Peminjaman',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final listSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchCtrl,
          style: TextStyle(color: titleColor, fontSize: 13),
          decoration: InputDecoration(
              prefixIcon: Icon(Icons.search, color: mutedColor),
              hintText: 'Cari nama peminjam atau kegiatan...',
              isDense: true),
          onChanged: state.setSearchLoan,
        ),
        const SizedBox(height: 16),
        Text(
          'Daftar Pengajuan & Peminjaman Aktif (${state.filteredLoans.length})',
          style: TextStyle(
              fontWeight: FontWeight.bold, fontSize: 15, color: titleColor),
        ),
        const SizedBox(height: 10),
        if (state.filteredLoans.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: Text('Tidak ada antrean pengajuan maupun alat dipinjam.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedColor)),
            ),
          )
        else
          LayoutBuilder(
            builder: (ctx, constraints) {
              final cols = constraints.maxWidth > 680 ? 2 : 1;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: state.filteredLoans.map((loan) {
                  final w = cols == 2
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;
                  return SizedBox(
                    width: w,
                    child: _buildLoanCard(state, loan, isAdmin, isDark),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );

    return RefreshIndicator(
      onRefresh: () async => await state.loadLoans(),
      child: DesktopSplitView(
        leftPanel: formSection,
        rightPanel: listSection,
      ),
    );
  }

  Widget _buildLoanCard(
      AppState state, Loan loan, bool isAdmin, bool isDark) {
    final surfaceColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    final titleColor =
        isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);
    final bodyColor =
        isDark ? const Color(0xFFD4D4D8) : const Color(0xFF334155);
    final mutedColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);
    final accentTeal =
        isDark ? const Color(0xFF34D399) : const Color(0xFF0F766E);

    final item = state.items.where((i) => i.id == loan.itemId).firstOrNull;
    final nama = item != null
        ? '${item.kodeBarang} - ${item.namaBarang}'
        : 'ID ${loan.itemId}';
    final isPending = loan.status == 'Menunggu ACC';
    final isUrgent = loan.isDueToday || loan.isOverdue;
    final isH2 = loan.isDueSoonH2;

    final Color cardBorderColor = isUrgent
        ? (isDark
            ? const Color(0xFFEF4444).withValues(alpha: 0.6)
            : Colors.red.shade400)
        : isH2
            ? (isDark
                ? const Color(0xFFF97316).withValues(alpha: 0.6)
                : Colors.orange.shade400)
            : isPending
                ? (isDark
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                    : Colors.amber.shade400)
                : borderColor;

    final Color badgeBg = isUrgent
        ? (isDark
            ? const Color(0xFFEF4444).withValues(alpha: 0.16)
            : Colors.red.shade100)
        : isH2
            ? (isDark
                ? const Color(0xFFF97316).withValues(alpha: 0.16)
                : Colors.orange.shade100)
            : isPending
                ? (isDark
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                    : Colors.amber.shade100)
                : (isDark
                    ? const Color(0xFF10B981).withValues(alpha: 0.16)
                    : const Color(0xFFCCFBF1));

    final Color badgeFg = isUrgent
        ? (isDark ? const Color(0xFFFCA5A5) : Colors.red.shade900)
        : isH2
            ? (isDark ? const Color(0xFFFED7AA) : Colors.orange.shade900)
            : isPending
                ? (isDark ? const Color(0xFFFDE68A) : Colors.amber.shade900)
                : (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF0F766E));

    return Card(
      color: surfaceColor,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: cardBorderColor,
          width: (isUrgent || isH2 || isPending) ? 1.3 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: badgeBg, borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    isUrgent
                        ? (loan.isOverdue
                            ? 'TERLAMBAT KEMBALI!'
                            : 'DEADLINE HARI INI!')
                        : isH2
                            ? 'H-${loan.sisaHariTenggat} PENGEMBALIAN'
                            : isPending
                                ? 'MENUNGGU ACC'
                                : 'SEDANG DIPINJAM',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: badgeFg),
                  ),
                ),
                const Spacer(),
                Text(formatDateTime(loan.tglPinjam),
                    style: TextStyle(fontSize: 11, color: mutedColor)),
              ],
            ),
            const SizedBox(height: 8),
            Text(nama,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: titleColor)),
            const SizedBox(height: 6),
            Text('Peminjam: ${loan.namaPeminjam}',
                style: TextStyle(fontSize: 12, color: bodyColor)),
            Text('Kegiatan: ${loan.kegiatan}',
                style: TextStyle(fontSize: 12, color: bodyColor)),
            if (loan.tglKembaliRencana != null)
              Text(
                'Batas Kembali: ${DateFormat('dd MMM yyyy', 'id_ID').format(loan.tglKembaliRencana!)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isUrgent
                      ? (isDark
                          ? const Color(0xFFF87171)
                          : Colors.red.shade700)
                      : isH2
                          ? (isDark
                              ? const Color(0xFFFB923C)
                              : Colors.orange.shade800)
                          : accentTeal,
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: Text('Jaminan: ${loan.jaminanSekret}',
                      style: TextStyle(fontSize: 12, color: bodyColor)),
                ),
                if (loan.fotoKtp != null && loan.fotoKtp!.isNotEmpty)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () =>
                        _previewRemoteKtp(loan.fotoKtp!, loan.namaPeminjam),
                    icon: const Icon(Icons.badge_outlined, size: 15),
                    label: const Text('Lihat Foto KTP',
                        style: TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            Text('Petugas: ${loan.petugasPenerima}',
                style: TextStyle(fontSize: 12, color: mutedColor)),
            if (isAdmin) ...[
              const SizedBox(height: 10),
              if (isPending)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? const Color(0xFFF87171)
                              : Colors.red.shade700,
                          side: BorderSide(
                              color: isDark
                                  ? const Color(0xFFEF4444)
                                      .withValues(alpha: 0.4)
                                  : Colors.red.shade300),
                        ),
                        onPressed: () async {
                          await state.rejectLoan(loan);
                          _snack('Pengajuan peminjaman ditolak.');
                        },
                        icon: const Icon(Icons.close, size: 16),
                        label:
                            const Text('Tolak', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          await state.approveLoan(loan.id, loan.itemId);
                          _snack('Pengajuan di-ACC & stok terpotong!');
                        },
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('ACC Pinjam',
                            style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10)),
                    onPressed: () => _returnItem(state, loan),
                    icon: const Icon(Icons.assignment_return, size: 16),
                    label: const Text('Konfirmasi Pengembalian Alat',
                        style: TextStyle(fontSize: 12)),
                  ),
                ),
            ]
          ],
        ),
      ),
    );
  }

  Future<void> _returnItem(AppState state, Loan loan) async {
    final ctrl = TextEditingController(text: 'Mulus');
    final minus = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kondisi saat dikembalikan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
                controller: ctrl,
                decoration:
                    const InputDecoration(hintText: 'Mulus / minus...')),
            const SizedBox(height: 8),
            const Text(
              '*Foto KTP jaminan akan otomatis dihapus dari server setelah dikembalikan.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (minus != null) {
      await state.returnLoan(loan, minus);
      _snack('Barang dikembalikan & foto jaminan dibersihkan!');
    }
  }
}