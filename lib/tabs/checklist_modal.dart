import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';

class ChecklistModal extends StatefulWidget {
  final int expeditionId;
  final String expeditionName;
  const ChecklistModal(
      {super.key, required this.expeditionId, required this.expeditionName});

  @override
  State<ChecklistModal> createState() => _ChecklistModalState();
}

class _ChecklistModalState extends State<ChecklistModal> {
  List<ExpeditionItem> _rows = [];
  int? _selectedItemId;
  final _picCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _picCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final state = context.read<AppState>();
    final rows = await state.getChecklist(widget.expeditionId);
    if (mounted) setState(() => _rows = rows);
  }

  Future<void> _add(AppState state) async {
    if (_selectedItemId == null) return;
    await state.addChecklistItem({
      'expedition_id': widget.expeditionId,
      'item_id': _selectedItemId,
      'pic_alat': _picCtrl.text.trim(),
      'catatan_awal': _catatanCtrl.text.trim(),
      'status_bawa': 'Pending',
    });
    _picCtrl.clear();
    _catatanCtrl.clear();
    setState(() => _selectedItemId = null);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isAdmin = state.isAdmin;
    final available = state.items.where((i) => !i.isDipinjam).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final surfaceColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final subCardColor =
        isDark ? const Color(0xFF121215) : const Color(0xFFF8FAFC);
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    final titleColor =
        isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);
    final mutedColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);

    return Dialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 700),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                      child: Text('Checklist: ${widget.expeditionName}',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: titleColor))),
                  IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context)),
                ],
              ),
              Divider(color: borderColor),
              if (isAdmin) ...[
                DropdownButtonFormField<int>(
                  initialValue: _selectedItemId,
                  dropdownColor: surfaceColor,
                  style: TextStyle(color: titleColor, fontSize: 13),
                  isDense: true,
                  decoration: const InputDecoration(labelText: 'Pilih Alat'),
                  items: available
                      .map((i) => DropdownMenuItem(
                          value: i.id,
                          child: Text('${i.kodeBarang} - ${i.namaBarang}',
                              overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedItemId = v),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                      child: TextField(
                          controller: _picCtrl,
                          style: TextStyle(color: titleColor, fontSize: 13),
                          decoration: const InputDecoration(
                              labelText: 'Nama Penanggung Jawab',
                              isDense: true))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: TextField(
                          controller: _catatanCtrl,
                          style: TextStyle(color: titleColor, fontSize: 13),
                          decoration: const InputDecoration(
                              labelText: 'Catatan Awal', isDense: true))),
                ]),
                const SizedBox(height: 10),
                ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _add(state),
                    child: const Text('Tambah Alat')),
                Divider(color: borderColor),
              ],
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _rows.length,
                  itemBuilder: (context, index) {
                    final row = _rows[index];
                    final item = state.items
                        .where((i) => i.id == row.itemId)
                        .firstOrNull;
                    final nama = item != null
                        ? '${item.kodeBarang} - ${item.namaBarang}'
                        : 'ID ${row.itemId}';

                    return Card(
                      color: subCardColor,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nama,
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    color: titleColor)),
                            const SizedBox(height: 2),
                            Text('PIC: ${row.picAlat}',
                                style: TextStyle(
                                    fontSize: 11.5, color: mutedColor)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: isAdmin
                                      ? () async {
                                          await state.toggleChecklistStatus(
                                              row.id,
                                              row.statusBawa == 'Checked'
                                                  ? 'Pending'
                                                  : 'Checked');
                                          _refresh();
                                        }
                                      : null,
                                  child: Text(
                                      row.statusBawa == 'Checked'
                                          ? '✅ Berangkat'
                                          : '⏳ Belum',
                                      style: const TextStyle(fontSize: 11.5)),
                                ),
                                if (row.kondisiPulang != null)
                                  Text(row.kondisiPulang!,
                                      style: TextStyle(
                                          fontSize: 11.5,
                                          color: isDark
                                              ? const Color(0xFF34D399)
                                              : Colors.green,
                                          fontWeight: FontWeight.bold))
                                else if (isAdmin)
                                  TextButton(
                                    onPressed: () async {
                                      final ctrl = TextEditingController(
                                          text: 'Mulus / Aman');
                                      final res = await showDialog<String>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title:
                                              const Text('Kondisi saat pulang'),
                                          content: TextField(controller: ctrl),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: const Text('Batal')),
                                            ElevatedButton(
                                                onPressed: () => Navigator.pop(
                                                    ctx, ctrl.text),
                                                child: const Text('Simpan')),
                                          ],
                                        ),
                                      );
                                      if (res != null) {
                                        await state.returnChecklistItem(
                                            row.id, row.itemId, res);
                                        _refresh();
                                      }
                                    },
                                    child: const Text('Catat Pulang',
                                        style: TextStyle(fontSize: 11.5)),
                                  ),
                                if (isAdmin)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 17, color: Colors.redAccent),
                                    onPressed: () async {
                                      await state.deleteChecklistItem(
                                          row.id, row.itemId);
                                      _refresh();
                                    },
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
              if (_rows.isEmpty)
                Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text('Belum ada alat dalam checklist.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: mutedColor))),
            ],
          ),
        ),
      ),
    );
  }
}
