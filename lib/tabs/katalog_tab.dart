import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';

class KatalogTab extends StatefulWidget {
  const KatalogTab({super.key});
  @override
  State<KatalogTab> createState() => _KatalogTabState();
}

class _KatalogTabState extends State<KatalogTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  static const _kategoris = [
    'Gunung Hutan',
    'Panjat Tebing',
    'Caving',
    'Rafting',
    'Peralatan Sekret'
  ];

  static const _kondisis = [
    'Baik / Layak Pakai',
    'Rusak Ringan',
    'Rusak Berat / Tidak Layak'
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val, AppState state) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      state.setSearchQuery(val);
    });
  }

  void _openItemFormModal(BuildContext context, AppState state,
      {Item? editItem}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final titleColor =
        isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);

    final formKey = GlobalKey<FormState>();
    String selectedKategori =
        editItem != null && _kategoris.contains(editItem.kategori)
            ? editItem.kategori
            : 'Gunung Hutan';

    String initialKondisi = 'Baik / Layak Pakai';
    if (editItem != null) {
      if (editItem.kondisi.toLowerCase().contains('berat') ||
          editItem.kondisi.toLowerCase().contains('tidak layak')) {
        initialKondisi = 'Rusak Berat / Tidak Layak';
      } else if (editItem.kondisi.toLowerCase().contains('ringan')) {
        initialKondisi = 'Rusak Ringan';
      }
    }
    String selectedKondisi = initialKondisi;

    final kodeCtrl = TextEditingController(
      text: editItem?.kodeBarang ?? state.generateNextCode(selectedKategori),
    );
    final namaCtrl = TextEditingController(text: editItem?.namaBarang ?? '');
    final jumlahCtrl = TextEditingController(text: '${editItem?.jumlah ?? 1}');
    final satuanCtrl = TextEditingController(text: editItem?.satuan ?? 'Unit');
    final lokasiCtrl =
        TextEditingController(text: editItem?.lokasi ?? 'Gudang Sekretariat');
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        editItem == null ? Icons.add_box : Icons.edit_note,
                        color: isDark
                            ? const Color(0xFF34D399)
                            : const Color(0xFF0F766E),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        editItem == null ? 'Tambah Alat Baru' : 'Edit Data Alat',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: titleColor),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedKategori,
                          dropdownColor: surfaceColor,
                          style: TextStyle(color: titleColor, fontSize: 12),
                          isDense: true,
                          decoration:
                              const InputDecoration(labelText: 'Kategori'),
                          items: _kategoris
                              .map((k) => DropdownMenuItem(
                                  value: k,
                                  child: Text(k,
                                      style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setModalState(() {
                              selectedKategori = v;
                              if (editItem == null) {
                                kodeCtrl.text = state.generateNextCode(v);
                              }
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: kodeCtrl,
                          style: TextStyle(color: titleColor, fontSize: 13),
                          decoration: const InputDecoration(
                              labelText: 'Kode Alat', isDense: true),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? 'Wajib' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: namaCtrl,
                    style: TextStyle(color: titleColor, fontSize: 13),
                    decoration: const InputDecoration(
                        labelText: 'Nama Alat', isDense: true),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nama alat wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: jumlahCtrl,
                          style: TextStyle(color: titleColor, fontSize: 13),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Jumlah', isDense: true),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Min 1' : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: satuanCtrl,
                          style: TextStyle(color: titleColor, fontSize: 13),
                          decoration: const InputDecoration(
                              labelText: 'Satuan', isDense: true),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? 'Wajib' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedKondisi,
                    dropdownColor: surfaceColor,
                    style: TextStyle(color: titleColor, fontSize: 12),
                    isDense: true,
                    decoration: const InputDecoration(labelText: 'Kondisi Alat'),
                    items: _kondisis
                        .map((k) => DropdownMenuItem(
                            value: k,
                            child: Text(k,
                                style: const TextStyle(fontSize: 12))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedKondisi = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: lokasiCtrl,
                    style: TextStyle(color: titleColor, fontSize: 13),
                    decoration: const InputDecoration(
                        labelText: 'Lokasi Penyimpanan', isDense: true),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Lokasi wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setModalState(() => isSaving = true);
                            final data = {
                              'kode_barang': kodeCtrl.text.trim(),
                              'nama_barang': namaCtrl.text.trim(),
                              'kategori': selectedKategori,
                              'jumlah': int.tryParse(jumlahCtrl.text) ?? 1,
                              'satuan': satuanCtrl.text.trim(),
                              'kondisi': selectedKondisi,
                              'lokasi': lokasiCtrl.text.trim(),
                            };
                            await state.saveItem(data, editId: editItem?.id);
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Data alat berhasil disimpan!'),
                                  backgroundColor: Color(0xFF0F766E),
                                ),
                              );
                            }
                          },
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            editItem == null
                                ? 'SIMPAN ALAT'
                                : 'UPDATE DATA ALAT',
                            style: const TextStyle(fontWeight: FontWeight.bold),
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

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isAdmin = state.isAdmin;
    final items = state.filteredItems;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final headerBg = isDark ? const Color(0xFF121215) : Colors.white;
    final surfaceColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    final titleColor =
        isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);
    final bodyColor =
        isDark ? const Color(0xFFD4D4D8) : const Color(0xFF334155);
    final mutedColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              onPressed: () => _openItemFormModal(context, state),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Alat',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : null,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            color: headerBg,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStat('Total', state.totalItems, titleColor, mutedColor),
                _buildStat(
                    'Layak',
                    state.layakItems,
                    isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
                    mutedColor),
                _buildStat(
                    'Rusak',
                    state.rusakItems,
                    isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                    mutedColor),
                _buildStat(
                    'Dipinjam',
                    state.dipinjamItems,
                    isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
                    mutedColor),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            decoration: BoxDecoration(
              color: headerBg,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  style: TextStyle(color: titleColor, fontSize: 13),
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 20, color: mutedColor),
                    hintText: 'Cari kode atau nama alat...',
                    isDense: true,
                    suffixIcon: state.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              state.setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) => _onSearchChanged(val, state),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: state.filterKategori,
                        dropdownColor: surfaceColor,
                        style: TextStyle(color: titleColor, fontSize: 12),
                        isDense: true,
                        items: ['Semua', ..._kategoris]
                            .map((k) => DropdownMenuItem(
                                value: k,
                                child: Text(k,
                                    style: const TextStyle(fontSize: 12))))
                            .toList(),
                        onChanged: (v) =>
                            v != null ? state.setFilterKategori(v) : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: state.filterSort,
                        dropdownColor: surfaceColor,
                        style: TextStyle(color: titleColor, fontSize: 12),
                        isDense: true,
                        items: const [
                          DropdownMenuItem(
                              value: 'oldest',
                              child: Text('Kode A-Z',
                                  style: TextStyle(fontSize: 12))),
                          DropdownMenuItem(
                              value: 'newest',
                              child: Text('Kode Z-A',
                                  style: TextStyle(fontSize: 12))),
                        ],
                        onChanged: (v) =>
                            v != null ? state.setFilterSort(v) : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => state.syncAllSilent(force: true),
              child: items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 100),
                        Center(
                            child: Text('📭 Tidak ada data alat.',
                                style: TextStyle(color: mutedColor)))
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 84),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Card(
                          color: surfaceColor,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF27272A)
                                            : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(item.kodeBarang,
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                              fontFamily: 'monospace',
                                              color: isDark
                                                  ? const Color(0xFFE4E4E7)
                                                  : const Color(0xFF334155))),
                                    ),
                                    _StatusBadge(
                                        isDipinjam: item.stokTersedia <= 0 ||
                                            item.isDipinjam),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(item.namaBarang,
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: titleColor)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.location_on_outlined,
                                        size: 14, color: mutedColor),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        '${item.kategori} • Lokasi: ${item.lokasi}',
                                        style: TextStyle(
                                            fontSize: 12, color: mutedColor),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Total: ${item.jumlah} ${item.satuan}  |  Dipinjam: ${item.jumlahDipinjam}',
                                      style: TextStyle(
                                          fontSize: 12, color: bodyColor),
                                    ),
                                    Text(
                                      'Tersisa: ${item.stokTersedia}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: item.stokTersedia > 0
                                            ? (isDark
                                                ? const Color(0xFF34D399)
                                                : const Color(0xFF059669))
                                            : (isDark
                                                ? const Color(0xFFF87171)
                                                : const Color(0xFFDC2626)),
                                      ),
                                    ),
                                  ],
                                ),
                                Divider(height: 18, color: borderColor),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: _KondisiBadge(
                                            kondisi: item.kondisi),
                                      ),
                                    ),
                                    if (isAdmin)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: Icon(Icons.edit_outlined,
                                                size: 20,
                                                color: isDark
                                                    ? const Color(0xFF34D399)
                                                    : const Color(0xFF0F766E)),
                                            tooltip: 'Edit Alat',
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(6),
                                            onPressed: () =>
                                                _openItemFormModal(
                                                    context, state,
                                                    editItem: item),
                                          ),
                                          const SizedBox(width: 4),
                                          IconButton(
                                            icon: const Icon(
                                                Icons.delete_outline,
                                                size: 20,
                                                color: Colors.redAccent),
                                            tooltip: 'Hapus Alat',
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(6),
                                            onPressed: () async {
                                              final ok = await showDialog<bool>(
                                                context: context,
                                                builder: (ctx) => AlertDialog(
                                                  title: const Text(
                                                      'Hapus alat ini?'),
                                                  content: Text(
                                                      'Yakin menghapus "${item.namaBarang}" dari katalog?'),
                                                  actions: [
                                                    TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                                ctx, false),
                                                        child: const Text(
                                                            'Batal')),
                                                    TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                                ctx, true),
                                                        child: const Text(
                                                            'Hapus',
                                                            style: TextStyle(
                                                                color: Colors
                                                                    .red))),
                                                  ],
                                                ),
                                              );
                                              if (ok == true) {
                                                await state.deleteItem(item.id);
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, int val, Color color, Color labelColor) {
    return Column(
      children: [
        Text('$val',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: labelColor)),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isDipinjam;
  const _StatusBadge({required this.isDipinjam});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: isDipinjam
              ? (isDark
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                  : const Color(0xFFFEF3C7))
              : (isDark
                  ? const Color(0xFF10B981).withValues(alpha: 0.16)
                  : const Color(0xFFECFDF5)),
          borderRadius: BorderRadius.circular(999)),
      child: Text(isDipinjam ? '● Dipinjam / Kosong' : '● Tersedia',
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDipinjam
                  ? (isDark
                      ? const Color(0xFFFCD34D)
                      : const Color(0xFFB45309))
                  : (isDark
                      ? const Color(0xFF6EE7B7)
                      : const Color(0xFF047857)))),
    );
  }
}

class _KondisiBadge extends StatelessWidget {
  final String kondisi;
  const _KondisiBadge({required this.kondisi});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color bg = isDark
        ? const Color(0xFF10B981).withValues(alpha: 0.16)
        : const Color(0xFFECFDF5);
    Color fg = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857);

    final kLower = kondisi.toLowerCase();
    if (kLower.contains('berat') ||
        kLower.contains('tidak layak') ||
        kLower.contains('patah')) {
      bg = isDark
          ? const Color(0xFFEF4444).withValues(alpha: 0.16)
          : const Color(0xFFFFE4E6);
      fg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFBE123C);
    } else if (kLower.contains('ringan') || kLower.contains('rusak')) {
      bg = isDark
          ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
          : const Color(0xFFFEF3C7);
      fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(kondisi,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: fg)),
    );
  }
}