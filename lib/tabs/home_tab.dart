import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../app_state.dart';

class HomeTab extends StatelessWidget {
  final Function(int) onNavigateToTab;

  const HomeTab({super.key, required this.onNavigateToTab});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Palet warna adaptif (Dark Mode Neutral Zinc vs Light Mode Slate)
    final surfaceColor = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0);
    final titleColor =
        isDark ? const Color(0xFFFAFAFA) : const Color(0xFF0F172A);
    final subtitleColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);

    final today = DateTime.now().toIso8601String().split('T').first;
    final upcomingEvents = state.expeditions
        .where((e) => e.tglBerangkat.compareTo(today) >= 0)
        .toList();

    final emptyStockItems =
        state.items.where((i) => i.stokTersedia <= 0).toList();
    final damagedItemsCount = state.rusakItems;
    final pendingLoansCount = state.pendingLoansCount;
    final dueTodayLoans = state.dueTodayOrOverdueLoans;
    final dueSoonLoans = state.dueSoonLoans;

    return RefreshIndicator(
      onRefresh: () => state.loadAll(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // HEADER SAPAAN PERSONAL
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF134E4A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: isDark
                  ? Border.all(color: const Color(0xFF27272A))
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, ${user?.namaLapangan ?? 'Anggota'}!',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Divisi ${user?.divisi ?? '-'} • ${user?.angkatan ?? '-'}',
                            style: const TextStyle(
                              color: Color(0xFF5EEAD4),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.sync, color: Color(0xFF5EEAD4)),
                      tooltip: 'Sinkronkan Data Terbaru',
                      onPressed: () {
                        state.syncAllSilent(force: true);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Data dashboard disinkronkan!'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildMiniStat('Total', '${state.totalItems}', Colors.white),
                    _buildMiniStat(
                        'Layak', '${state.layakItems}', const Color(0xFF34D399)),
                    _buildMiniStat('Dipinjam', '${state.dipinjamItems}',
                        const Color(0xFFFBBF24)),
                    _buildMiniStat(
                        'Rusak', '$damagedItemsCount', const Color(0xFFF87171)),
                  ],
                ),
              ],
            ),
          ),

          // BANNER DEADLINE HARI INI / TERLAMBAT (STANDBY SEKRETARIAT)
          if (dueTodayLoans.isNotEmpty) ...[
            const SizedBox(height: 14),
            InkWell(
              onTap: () => onNavigateToTab(2),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFFEF4444).withValues(alpha: 0.14)
                      : Colors.red.shade100,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFEF4444).withValues(alpha: 0.45)
                        : Colors.red.shade600,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.alarm_on,
                      color: isDark
                          ? const Color(0xFFF87171)
                          : Colors.red.shade900,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.isAdmin
                                ? 'STANDBY SEKRETARIAT HARI INI!'
                                : 'DEADLINE PENGEMBALIAN HARI INI!',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? const Color(0xFFFCA5A5)
                                  : Colors.red.shade900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.isAdmin
                                ? 'Ada ${dueTodayLoans.length} peminjaman jatuh tempo hari ini/lewat. Harap pengurus Logistik standby di sekretariat untuk serah terima alat!'
                                : 'Ada ${dueTodayLoans.length} alat jatuh tempo pengembalian hari ini. Segera koordinasi dengan Logistik di sekretariat.',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? const Color(0xFFFECACA)
                                  : Colors.red.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: isDark
                          ? const Color(0xFFF87171)
                          : Colors.red.shade900,
                    ),
                  ],
                ),
              ),
            ),
          ],

          // BANNER PENGINGAT H-2 PENGEMBALIAN
          if (dueSoonLoans.isNotEmpty) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => onNavigateToTab(2),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFFF97316).withValues(alpha: 0.14)
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFF97316).withValues(alpha: 0.4)
                        : Colors.orange.shade400,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_repeat,
                      color: isDark
                          ? const Color(0xFFFB923C)
                          : Colors.orange.shade800,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pengingat H-2: ${dueSoonLoans.length} peminjaman alat akan jatuh tempo dalam 1–2 hari ke depan.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? const Color(0xFFFED7AA)
                              : Colors.orange.shade900,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: isDark
                          ? const Color(0xFFFB923C)
                          : Colors.orange.shade800,
                    ),
                  ],
                ),
              ),
            ),
          ],

          // NOTIFIKASI PENGAJUAN PINJAM
          if (pendingLoansCount > 0) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => onNavigateToTab(2),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
                      : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
                        : Colors.amber.shade400,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active,
                      color: isDark
                          ? const Color(0xFFFBBF24)
                          : Colors.amber.shade800,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        state.isAdmin
                            ? 'Ada $pendingLoansCount pengajuan peminjaman divisi menunggu ACC!'
                            : 'Ada $pendingLoansCount pengajuan peminjaman sedang diproses Logistik.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? const Color(0xFFFDE68A)
                              : Colors.amber.shade900,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: isDark
                          ? const Color(0xFFFBBF24)
                          : Colors.amber.shade800,
                    ),
                  ],
                ),
              ),
            ),
          ],

          // PERINGATAN STOK HABIS / ALAT RUSAK
          if (emptyStockItems.isNotEmpty || damagedItemsCount > 0) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => onNavigateToTab(1),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFFEF4444).withValues(alpha: 0.12)
                      : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFEF4444).withValues(alpha: 0.35)
                        : Colors.red.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: isDark
                          ? const Color(0xFFF87171)
                          : Colors.red.shade700,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Perhatian: ${emptyStockItems.length} alat stok kosong & $damagedItemsCount alat butuh perbaikan.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFFECACA)
                              : Colors.red.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
          Text(
            'Menu Cepat',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 10),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 68,
            ),
            itemCount: 4,
            itemBuilder: (context, index) {
              final totalAlertPinjam =
                  pendingLoansCount + dueTodayLoans.length;
              final menus = [
                _buildMenuButton(
                  icon: Icons.inventory_2,
                  title: 'Katalog Alat',
                  color: const Color(0xFF10B981),
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  titleColor: titleColor,
                  onTap: () => onNavigateToTab(1),
                ),
                _buildMenuButton(
                  icon: Icons.assignment,
                  title: 'Peminjaman',
                  badge: totalAlertPinjam > 0 ? '$totalAlertPinjam' : null,
                  color: const Color(0xFFF59E0B),
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  titleColor: titleColor,
                  onTap: () => onNavigateToTab(2),
                ),
                _buildMenuButton(
                  icon: Icons.terrain,
                  title: 'Ekspedisi',
                  color: const Color(0xFF14B8A6),
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  titleColor: titleColor,
                  onTap: () => onNavigateToTab(3),
                ),
                _buildMenuButton(
                  icon: Icons.build,
                  title: 'Perbaikan',
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF475569),
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  titleColor: titleColor,
                  onTap: () => onNavigateToTab(4),
                ),
              ];
              return menus[index];
            },
          ),

          const SizedBox(height: 24),
          Text(
            'Acara / Ekspedisi Mendatang',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 10),
          if (upcomingEvents.isEmpty)
            Card(
              color: surfaceColor,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Text(
                    'Belum ada acara mendatang.',
                    style: TextStyle(color: subtitleColor),
                  ),
                ),
              ),
            )
          else
            ...upcomingEvents.map((exp) {
              final date = DateTime.tryParse(exp.tglBerangkat);
              final formattedDate = date != null
                  ? DateFormat('dd MMM yyyy').format(date)
                  : exp.tglBerangkat;

              return Card(
                color: surfaceColor,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isDark
                        ? const Color(0xFF10B981).withValues(alpha: 0.15)
                        : const Color(0xFFCCFBF1),
                    child: Icon(
                      Icons.terrain,
                      color: isDark
                          ? const Color(0xFF34D399)
                          : const Color(0xFF0F766E),
                    ),
                  ),
                  title: Text(
                    exp.namaKegiatan,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: titleColor,
                    ),
                  ),
                  subtitle: Text(
                    '${exp.lokasi}\n$formattedDate',
                    style: TextStyle(fontSize: 12, color: subtitleColor),
                  ),
                  isThreeLine: true,
                  trailing: Icon(Icons.chevron_right, color: subtitleColor),
                  onTap: () => onNavigateToTab(3),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: valueColor)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(fontSize: 10, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuButton({
    required IconData icon,
    required String title,
    required Color color,
    required Color surfaceColor,
    required Color borderColor,
    required Color titleColor,
    required VoidCallback onTap,
    String? badge,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: titleColor,
                ),
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}