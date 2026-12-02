import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';
import 'checklist_modal.dart';

class EkspedisiTab extends StatefulWidget {
  const EkspedisiTab({super.key});
  @override
  State<EkspedisiTab> createState() => _EkspedisiTabState();
}

class _EkspedisiTabState extends State<EkspedisiTab> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _lokasiCtrl = TextEditingController();
  final _ketuaCtrl = TextEditingController();
  final _bhpCtrl = TextEditingController();
  DateTime? _berangkat;
  DateTime? _pulang;

  @override
  void dispose() {
    _namaCtrl.dispose();
    _lokasiCtrl.dispose();
    _ketuaCtrl.dispose();
    _bhpCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(AppState state) async {
    if (!_formKey.currentState!.validate()) return;
    if (_berangkat == null || _pulang == null) {
      _snack('Isi tanggal berangkat & pulang');
      return;
    }

    await state.createExpedition({
      'nama_kegiatan': _namaCtrl.text.trim(),
      'lokasi': _lokasiCtrl.text.trim(),
      'tgl_berangkat': _berangkat!.toIso8601String().split('T').first,
      'tgl_pulang': _pulang!.toIso8601String().split('T').first,
      'ketua_tim': _ketuaCtrl.text.trim(),
      'catat_bhp': _bhpCtrl.text.trim(),
    });

    _formKey.currentState!.reset();
    _namaCtrl.clear();
    _lokasiCtrl.clear();
    _ketuaCtrl.clear();
    _bhpCtrl.clear();
    setState(() {
      _berangkat = null;
      _pulang = null;
    });
    _snack('Kegiatan ekspedisi berhasil dibuat!');
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickDate(bool isBerangkat) async {
    final picked = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime(2100));
    if (picked != null) {
      setState(() {
        if (isBerangkat) {
          _berangkat = picked;
        } else {
          _pulang = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isAdmin = state.isAdmin;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final surfaceColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    final titleColor =
        isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);
    final mutedColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (isAdmin)
          Card(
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
                        const Icon(Icons.terrain,
                            color: Color(0xFFEF4444), size: 20),
                        const SizedBox(width: 8),
                        Text('Buat Kegiatan Ekspedisi',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: titleColor)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                        controller: _namaCtrl,
                        style: TextStyle(color: titleColor, fontSize: 13),
                        decoration: const InputDecoration(
                            labelText: 'Nama Kegiatan', isDense: true),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib' : null),
                    const SizedBox(height: 10),
                    TextFormField(
                        controller: _lokasiCtrl,
                        style: TextStyle(color: titleColor, fontSize: 13),
                        decoration: const InputDecoration(
                            labelText: 'Lokasi Tujuan', isDense: true),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib' : null),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                          child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: titleColor,
                                side: BorderSide(color: borderColor),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: Icon(Icons.calendar_today,
                                  size: 15, color: mutedColor),
                              onPressed: () => _pickDate(true),
                              label: Text(
                                  _berangkat == null
                                      ? 'Tgl Berangkat'
                                      : _berangkat!
                                          .toIso8601String()
                                          .split('T')
                                          .first,
                                  style: const TextStyle(fontSize: 12)))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: titleColor,
                                side: BorderSide(color: borderColor),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: Icon(Icons.event,
                                  size: 15, color: mutedColor),
                              onPressed: () => _pickDate(false),
                              label: Text(
                                  _pulang == null
                                      ? 'Tgl Pulang'
                                      : _pulang!
                                          .toIso8601String()
                                          .split('T')
                                          .first,
                                  style: const TextStyle(fontSize: 12)))),
                    ]),
                    const SizedBox(height: 10),
                    TextFormField(
                        controller: _ketuaCtrl,
                        style: TextStyle(color: titleColor, fontSize: 13),
                        decoration: const InputDecoration(
                            labelText: 'Ketua Tim', isDense: true),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib' : null),
                    const SizedBox(height: 10),
                    TextFormField(
                        controller: _bhpCtrl,
                        style: TextStyle(color: titleColor, fontSize: 13),
                        decoration: const InputDecoration(
                            labelText: 'Catatan BHP', isDense: true),
                        maxLines: 2),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () => _submit(state),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text('Buat Kegiatan',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text('Daftar Kegiatan',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14.5,
                color: titleColor)),
        const SizedBox(height: 10),
        ...state.expeditions.map((exp) => _ExpeditionCard(
              exp: exp,
              isAdmin: isAdmin,
              onDelete: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Hapus kegiatan ini?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Hapus',
                              style: TextStyle(color: Colors.red))),
                    ],
                  ),
                );
                if (ok == true) await state.deleteExpedition(exp.id);
              },
            )),
        if (state.expeditions.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Text('🏔️ Belum ada kegiatan ekspedisi.',
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor)),
          ),
      ],
    );
  }
}

class _ExpeditionCard extends StatelessWidget {
  final Expedition exp;
  final bool isAdmin;
  final VoidCallback onDelete;
  const _ExpeditionCard(
      {required this.exp, required this.isAdmin, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    final titleColor =
        isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);
    final bodyColor =
        isDark ? const Color(0xFFD4D4D8) : const Color(0xFF334155);
    final mutedColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);

    return Card(
      color: surfaceColor,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text('🏔️ ${exp.namaKegiatan}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                            color: titleColor))),
                if (isAdmin)
                  IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 19, color: Colors.redAccent),
                      onPressed: onDelete),
              ],
            ),
            const SizedBox(height: 4),
            Text('📍 ${exp.lokasi} • 👤 ${exp.ketuaTim}',
                style: TextStyle(fontSize: 12.5, color: bodyColor)),
            const SizedBox(height: 2),
            Text('📅 ${exp.tglBerangkat} → ${exp.tglPulang}',
                style: TextStyle(fontSize: 12, color: mutedColor)),
            if (exp.catatBhp != null && exp.catatBhp!.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: isDark
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
                            : const Color(0xFFFDE68A))),
                child: Text('📦 Logistik BHP: ${exp.catatBhp}',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: isDark
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFF78350F))),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: titleColor,
                  side: BorderSide(color: borderColor),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: Icon(Icons.checklist,
                    size: 18,
                    color: isDark
                        ? const Color(0xFF34D399)
                        : const Color(0xFF0F766E)),
                label: const Text('Checklist Alat'),
                onPressed: () => showDialog(
                    context: context,
                    builder: (_) => ChecklistModal(
                        expeditionId: exp.id,
                        expeditionName: exp.namaKegiatan)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
