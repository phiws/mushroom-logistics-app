import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../app_state.dart';
import '../models.dart';

class LogProfilTab extends StatelessWidget {
  const LogProfilTab({super.key});

  void _openMemberManager(BuildContext context, AppState state) async {
    await state.loadAllUsers();
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        maxChildSize: 0.92,
        minChildSize: 0.5,
        expand: false,
        builder: (_, scrollCtrl) => Consumer<AppState>(
          builder: (context, appState, _) {
            final users = appState.allUsers;
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.manage_accounts,
                          color: Color(0xFF0F766E)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Kelola Anggota & Hak Akses',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () =>
                            _showAddMemberDialog(context, appState),
                        icon: const Icon(Icons.person_add, size: 16),
                        label: const Text('Tambah Akun',
                            style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      )
                    ],
                  ),
                  const Text(
                    'Tambah anggota baru, ubah divisi kepengurusan, atau reset password.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final member = users[index];
                        final isSelf = member.id == appState.currentUser?.id;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: member.isSuperAdmin
                                  ? const Color(0xFFD97706)
                                  : member.isLogistik
                                      ? const Color(0xFF0F766E)
                                      : Colors.blueGrey.shade100,
                              child: Icon(
                                member.isSuperAdmin
                                    ? Icons.shield
                                    : Icons.person,
                                color: member.isLogistik
                                    ? Colors.white
                                    : Colors.blueGrey.shade700,
                              ),
                            ),
                            title: Text(
                              '${member.namaLengkap} "${member.namaLapangan}"',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            subtitle: Text(
                              'User: ${member.username} • ${member.angkatan} • ${member.divisi}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined,
                                      color: Color(0xFF0F766E)),
                                  tooltip: 'Edit Role / Reset Password',
                                  onPressed: () => _showEditMemberDialog(
                                      context, appState, member),
                                ),
                                if (!isSelf && !member.isSuperAdmin)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: Colors.redAccent),
                                    tooltip: 'Hapus Akun',
                                    onPressed: () async {
                                      await appState.deleteMember(
                                          member.id, member.namaLapangan);
                                    },
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _showAddMemberDialog(BuildContext context, AppState state) {
    final namaLengkapCtrl = TextEditingController();
    final namaLapanganCtrl = TextEditingController();
    final angkatanCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String selectedDivisi = 'Logistik';
    bool isSaving = false;

    final divisiOptions = [
      'Super Admin',
      'Logistik',
      'Pubdok',
      'Humas',
      'P3K',
      'Operasional',
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.person_add, color: Color(0xFF0F766E)),
              SizedBox(width: 8),
              Text('Buat Akun Anggota', style: TextStyle(fontSize: 18)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: namaLengkapCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: namaLapanganCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lapangan',
                          prefixIcon: Icon(Icons.terrain_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: angkatanCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Angkatan',
                          hintText: 'Misal: XIV',
                          prefixIcon: Icon(Icons.military_tech_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedDivisi,
                  decoration: const InputDecoration(
                    labelText: 'Role / Divisi',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  items: divisiOptions
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) selectedDivisi = v;
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: usernameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Username Login',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passwordCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Password Awal',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
              ),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (namaLengkapCtrl.text.trim().isEmpty ||
                          namaLapanganCtrl.text.trim().isEmpty ||
                          angkatanCtrl.text.trim().isEmpty ||
                          usernameCtrl.text.trim().isEmpty ||
                          passwordCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Semua kolom wajib diisi!')),
                        );
                        return;
                      }

                      setDialogState(() => isSaving = true);
                      final err = await state.register(
                        username: usernameCtrl.text,
                        password: passwordCtrl.text,
                        namaLengkap: namaLengkapCtrl.text,
                        namaLapangan: namaLapanganCtrl.text,
                        angkatan: angkatanCtrl.text,
                        divisi: selectedDivisi,
                      );

                      if (!ctx.mounted) return;
                      setDialogState(() => isSaving = false);

                      if (err != null) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(err)));
                      } else {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Akun "${namaLapanganCtrl.text.trim()}" berhasil dibuat!'),
                            backgroundColor: const Color(0xFF0F766E),
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Buat Akun'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditMemberDialog(
      BuildContext context, AppState state, AppUser member) {
    String selectedDivisi = member.divisi;
    final passCtrl = TextEditingController();
    final divisiOptions = [
      'Super Admin',
      'Logistik',
      'Pubdok',
      'Humas',
      'P3K',
      'Operasional'
    ];
    if (!divisiOptions.contains(selectedDivisi)) {
      divisiOptions.add(selectedDivisi);
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Anggota: ${member.namaLapangan}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: selectedDivisi,
              decoration: const InputDecoration(labelText: 'Role / Divisi'),
              items: divisiOptions
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) {
                if (v != null) selectedDivisi = v;
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passCtrl,
              decoration: const InputDecoration(
                labelText: 'Password Baru (Opsional)',
                hintText: 'Kosongkan jika tidak diubah',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white),
            onPressed: () async {
              await state.updateMember(
                member.id,
                member.namaLapangan,
                selectedDivisi,
                newPassword: passCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan Perubahan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser!;
    final logs = state.filteredLogs;

    return RefreshIndicator(
      onRefresh: () => state.loadActivityLogs(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // KARTU IDENTITAS DIGITAL ANGGOTA
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF134E4A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: user.isSuperAdmin
                            ? const Color(0xFFD97706)
                            : user.isLogistik
                                ? const Color(0xFF0D9488)
                                : Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        user.isSuperAdmin
                            ? 'SUPER ADMIN'
                            : 'DIVISI ${user.divisi.toUpperCase()}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11),
                      ),
                    ),
                    Text(
                      'Angkatan ${user.angkatan}',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  '"${user.namaLapangan.toUpperCase()}"',
                  style: const TextStyle(
                    color: Color(0xFF5EEAD4),
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  user.namaLengkap,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 14),
                const Divider(color: Colors.white24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            user.isSuperAdmin
                                ? Icons.shield
                                : user.isLogistik
                                    ? Icons.verified_user
                                    : Icons.assignment_ind,
                            color: Colors.white70,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              user.isSuperAdmin
                                  ? 'Kontrol Penuh (Sistem, Anggota & Gudang)'
                                  : user.isLogistik
                                      ? 'Admin Logistik (Kelola Gudang & ACC)'
                                      : 'Akses Divisi (Ajukan Peminjaman)',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.amberAccent,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => state.logout(),
                      icon: const Icon(Icons.logout, size: 16),
                      label:
                          const Text('Keluar', style: TextStyle(fontSize: 12)),
                    )
                  ],
                ),
              ],
            ),
          ),

          // PANEL SUPER ADMIN: KELOLA ANGGOTA
          if (user.isSuperAdmin) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: const Color(0xFF5EEAD4),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _openMemberManager(context, state),
                icon: const Icon(Icons.manage_accounts),
                label: const Text(
                  'Kelola Akun Anggota & Hak Akses (Super Admin)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ),
          ],

          const SizedBox(height: 22),
          Row(
            children: [
              const Icon(Icons.history_edu, color: Color(0xFF0F766E)),
              const SizedBox(width: 8),
              const Text(
                'Log Aktivitas & Audit Trail',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              if (user.isSuperAdmin && state.activityLogs.isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => state.clearAllActivityLogs(),
                  icon: const Icon(Icons.delete_sweep, size: 18),
                  label:
                      const Text('Bersihkan', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // PENCARIAN & FILTER CHIP LOG
          TextField(
            onChanged: state.setSearchLogQuery,
            decoration: const InputDecoration(
              hintText: 'Cari nama anggota, nama lapangan, atau aksi...',
              prefixIcon: Icon(Icons.search, size: 20),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Login', 'Barang', 'Peminjaman'].map((type) {
                final isSelected = state.filterLogType == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(type),
                    selected: isSelected,
                    selectedColor: const Color(0xFFCCFBF1),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? const Color(0xFF0F766E)
                          : Colors.black87,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                    onSelected: (_) => state.setFilterLogType(type),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          if (logs.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Tidak ada riwayat aktivitas yang sesuai.'),
              ),
            )
          else
            ...logs.map((log) {
              final waktu = log.createdAt != null
                  ? DateFormat('dd MMM, HH:mm', 'id_ID').format(log.createdAt!)
                  : '-';
              final isLogin = log.aksi.toLowerCase().contains('login') ||
                  log.aksi.toLowerCase().contains('logout');
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isLogin
                        ? const Color(0xFFCCFBF1)
                        : Colors.amber.shade50,
                    child: Icon(
                      isLogin ? Icons.login : Icons.edit_note,
                      color: isLogin
                          ? const Color(0xFF0F766E)
                          : Colors.amber.shade800,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    '${log.namaLengkap} "${log.namaLapangan}" (${log.angkatan} • ${log.divisi})',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(log.aksi, style: const TextStyle(fontSize: 12)),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        waktu,
                        style:
                            const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      if (user.isSuperAdmin) ...[
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: Colors.redAccent),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => state.deleteActivityLog(log.id),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}