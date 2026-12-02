import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../utils/formatters.dart';

class MaintenanceTab extends StatefulWidget {
  const MaintenanceTab({super.key});
  @override
  State<MaintenanceTab> createState() => _MaintenanceTabState();
}

class _MaintenanceTabState extends State<MaintenanceTab> {
  final _formKey = GlobalKey<FormState>();
  final _kegiatanCtrl = TextEditingController();
  final _biayaCtrl = TextEditingController(text: '0');
  final _searchCtrl = TextEditingController();
  int? _selectedItemId;
  String _metode = 'Mandiri (Dikerjakan Internal Tim)';

  Future<void> _submit(AppState state) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedItemId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih alat terlebih dahulu')));
      return;
    }

    await state.addMaintenance({
      'item_id': _selectedItemId,
      'kegiatan_maintenance': '${_kegiatanCtrl.text.trim()} [Metode: $_metode]',
      'biaya': int.tryParse(_biayaCtrl.text) ?? 0,
      'petugas': state.autoPetugasName, // Auto-Fill Petugas
      'tgl_maintenance': DateTime.now().toIso8601String(),
    });

    _kegiatanCtrl.clear();
    _biayaCtrl.text = '0';
    setState(() => _selectedItemId = null);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Log pemeliharaan berhasil disimpan!')));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isAdmin = state.isAdmin;

    return RefreshIndicator(
      onRefresh: () async => await state.loadMaintenance(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari tindakan atau petugas...',
                  isDense: true),
              onChanged: state.setSearchMaint,
            ),
          ),

          if (isAdmin)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Catat Perbaikan & Perawatan',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _selectedItemId,
                        decoration: const InputDecoration(
                            labelText: 'Pilih Alat', isDense: true),
                        items: state.items
                            .map((i) => DropdownMenuItem(
                                value: i.id,
                                child: Text('${i.kodeBarang} - ${i.namaBarang}',
                                    overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedItemId = v),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                          controller: _kegiatanCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Tindakan Perbaikan', isDense: true),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Wajib diisi' : null),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _metode,
                        isDense: true,
                        decoration: const InputDecoration(labelText: 'Metode'),
                        items: const [
                          DropdownMenuItem(
                              value: 'Mandiri (Dikerjakan Internal Tim)',
                              child: Text('Mandiri (Internal)',
                                  style: TextStyle(fontSize: 12))),
                          DropdownMenuItem(
                              value: 'Laundry / Service Luar',
                              child: Text('Laundry / Service Luar',
                                  style: TextStyle(fontSize: 12))),
                        ],
                        onChanged: (v) =>
                            v != null ? setState(() => _metode = v) : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                          controller: _biayaCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Biaya (Rp)', isDense: true)),
                      const SizedBox(height: 8),

                      // AUTO-FILL PETUGAS PJ
                      TextFormField(
                        initialValue: state.autoPetugasName,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Petugas / PJ (Otomatis)',
                          prefixIcon: const Icon(Icons.verified_user,
                              size: 18, color: Color(0xFF0F766E)),
                          fillColor: const Color(0xFFCCFBF1).withValues(alpha: 0.4),
                          isDense: true,
                        ),
                      ),

                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => _submit(state),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F766E),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14)),
                        child: const Text('Simpan Log Perbaikan'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    '🔒 Khusus Divisi Logistik untuk mencatat riwayat perbaikan.',
                    textAlign: TextAlign.center),
              ),
            ),

          const SizedBox(height: 16),
          const Text('Riwayat Perbaikan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),

          if (state.filteredMaintenance.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Text('Belum ada riwayat perbaikan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF78716C))),
            )
          else
            ...state.filteredMaintenance.map((log) {
              final item =
                  state.items.where((i) => i.id == log.itemId).firstOrNull;
              final nama = item != null
                  ? '${item.kodeBarang} - ${item.namaBarang}'
                  : 'ID ${log.itemId}';
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(nama,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(log.kegiatanMaintenance,
                          style: const TextStyle(fontSize: 12)),
                      Text(
                          'Oleh: ${log.petugas} • ${formatDateTime(log.tglMaintenance)}',
                          style: const TextStyle(
                              fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                  trailing: Text(formatRupiah(log.biaya),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F766E),
                          fontSize: 12)),
                ),
              );
            }),
        ],
      ),
    );
  }
}