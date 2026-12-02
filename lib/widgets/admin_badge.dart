import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';

class AdminBadge extends StatelessWidget {
  const AdminBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final roleLabel = state.isSuperAdmin
        ? 'SUPER ADMIN'
        : (state.isAdmin ? 'LOGISTIK' : (user?.divisi.toUpperCase() ?? 'ANGGOTA'));

    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              user?.namaLapangan ?? 'Pengguna',
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFFD6D3D1),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: state.isAdmin
                    ? const Color(0xFF022C22)
                    : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: state.isAdmin
                      ? const Color(0xFF047857)
                      : const Color(0xFF475569),
                ),
              ),
              child: Text(
                roleLabel,
                style: TextStyle(
                  fontSize: 8,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  color: state.isAdmin
                      ? const Color(0xFF6EE7B7)
                      : const Color(0xFFCBD5E1),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Logout',
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.logout, size: 18),
          onPressed: () => _confirmLogout(context, state),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context, AppState state) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun'),
        content: const Text('Yakin ingin logout dari sistem logistik?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await state.logout();
    }
  }
}