import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

class SupabaseService {
  final SupabaseClient _db = Supabase.instance.client;

  static String hashPassword(String plainPassword) {
    final bytes = utf8.encode('kbm_salt_${plainPassword.trim()}');
    return sha256.convert(bytes).toString();
  }

  Future<List<Item>> fetchItems({
    String kategori = 'Semua',
    String sort = 'oldest',
  }) async {
    var query = _db.from('items').select();
    if (kategori != 'Semua') query = query.eq('kategori', kategori);
    final data = await query.order('kode_barang', ascending: sort == 'oldest');
    return (data as List).map((e) => Item.fromJson(e)).toList();
  }

  Future<void> insertItem(Map<String, dynamic> data) async =>
      await _db.from('items').insert(data);
  Future<void> updateItem(int id, Map<String, dynamic> data) async =>
      await _db.from('items').update(data).eq('id', id);
  Future<void> deleteItem(int id) async =>
      await _db.from('items').delete().eq('id', id);

  // Kompresi & Upload KTP ke Supabase Storage
  Future<String?> uploadKtp(Uint8List bytes) async {
    try {
      Uint8List uploadBytes = bytes;
      if (!kIsWeb) {
        try {
          uploadBytes = await FlutterImageCompress.compressWithList(
            bytes,
            minWidth: 800,
            minHeight: 800,
            quality: 70,
          );
        } catch (e) {
          debugPrint('Kompresi dilewati: $e');
        }
      }
      final fileName = 'ktp_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _db.storage.from('ktp_photos').uploadBinary(
            fileName,
            uploadBytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      return _db.storage.from('ktp_photos').getPublicUrl(fileName);
    } catch (e) {
      debugPrint('Error upload KTP: $e');
      return null;
    }
  }

  // Penghapusan otomatis foto KTP dari storage saat pengembalian selesai
  Future<void> deleteKtpByUrl(String? fotoUrl) async {
    if (fotoUrl == null || fotoUrl.isEmpty) return;
    try {
      final uri = Uri.parse(fotoUrl);
      final fileName = uri.pathSegments.last;
      if (fileName.isNotEmpty) {
        await _db.storage.from('ktp_photos').remove([fileName]);
      }
    } catch (e) {
      debugPrint('Gagal menghapus foto KTP lama: $e');
    }
  }

  Future<List<Loan>> fetchActiveLoans() async {
    final data = await _db
        .from('loans')
        .select()
        .eq('status', 'Dipinjam')
        .order('id', ascending: false);
    return (data as List).map((e) => Loan.fromJson(e)).toList();
  }

  Future<List<Loan>> fetchAllActiveAndPendingLoans() async {
    final data = await _db.from('loans').select().inFilter(
        'status', ['Menunggu ACC', 'Dipinjam']).order('id', ascending: false);
    return (data as List).map((e) => Loan.fromJson(e)).toList();
  }

  // Peminjaman Atomik oleh Logistik
  Future<void> createLoan(Map<String, dynamic> data) async {
    await _db.rpc('create_loan_atomic', params: {
      'p_item_id': data['item_id'],
      'p_nama_peminjam': data['nama_peminjam'],
      'p_kegiatan': data['kegiatan'],
      'p_jaminan_sekret': data['jaminan_sekret'],
      'p_foto_ktp': data['foto_ktp'],
      'p_minus_awal': data['minus_awal'],
      'p_petugas_penerima': data['petugas_penerima'],
      'p_tgl_kembali_rencana': data['tgl_kembali_rencana'],
    });
  }

  // Pengajuan oleh divisi lain (Stok gudang BELUM berkurang sampai di-ACC)
  Future<void> requestLoanOnly(Map<String, dynamic> data) async {
    data['status'] = 'Menunggu ACC';
    await _db.from('loans').insert(data);
  }

  // ACC Atomik oleh Logistik
  Future<void> approveLoan(int loanId, int itemId, String petugasAcc) async {
    await _db.rpc('approve_loan_atomic', params: {
      'p_loan_id': loanId,
      'p_item_id': itemId,
      'p_petugas': petugasAcc,
    });
  }

  // Tolak pengajuan peminjaman + hapus foto KTP jika ada
  Future<void> rejectLoan(int loanId, String petugasTolak,
      {String? fotoKtpUrl}) async {
    await _db.from('loans').update({
      'status': 'Ditolak',
      'petugas_penerima': 'Ditolak oleh $petugasTolak',
      'foto_ktp': null,
    }).eq('id', loanId);
    await deleteKtpByUrl(fotoKtpUrl);
  }

  // Pengembalian Atomik + hapus otomatis foto KTP
  Future<void> returnLoan(int loanId, int itemId, String minusPulang,
      {String? fotoKtpUrl}) async {
    await _db.rpc('return_loan_atomic', params: {
      'p_loan_id': loanId,
      'p_item_id': itemId,
      'p_minus_pulang': minusPulang,
    });
    await _db.from('loans').update({'foto_ktp': null}).eq('id', loanId);
    await deleteKtpByUrl(fotoKtpUrl);
  }

  Future<List<Expedition>> fetchExpeditions() async {
    final data =
        await _db.from('expeditions').select().order('id', ascending: false);
    return (data as List).map((e) => Expedition.fromJson(e)).toList();
  }

  Future<void> createExpedition(Map<String, dynamic> data) async =>
      await _db.from('expeditions').insert(data);
  Future<void> deleteExpedition(int id) async =>
      await _db.from('expeditions').delete().eq('id', id);

  Future<List<ExpeditionItem>> fetchChecklist(int expId) async {
    final data =
        await _db.from('expedition_items').select().eq('expedition_id', expId);
    return (data as List).map((e) => ExpeditionItem.fromJson(e)).toList();
  }

  Future<void> addChecklistItem(Map<String, dynamic> data) async {
    await _db.from('expedition_items').insert(data);
    final itemId = data['item_id'] as int;
    final item = await _db
        .from('items')
        .select('jumlah_dipinjam')
        .eq('id', itemId)
        .single();
    final newPinjam = (item['jumlah_dipinjam'] ?? 0) + 1;
    await _db
        .from('items')
        .update({'jumlah_dipinjam': newPinjam}).eq('id', itemId);
  }

  Future<void> updateChecklistStatus(int rowId, String status) async =>
      await _db
          .from('expedition_items')
          .update({'status_bawa': status}).eq('id', rowId);

  Future<void> returnChecklistItem(
      int rowId, int itemId, String kondisiPulang) async {
    await _db
        .from('expedition_items')
        .update({'kondisi_pulang': kondisiPulang}).eq('id', rowId);
    final item = await _db
        .from('items')
        .select('jumlah_dipinjam')
        .eq('id', itemId)
        .single();
    final newPinjam = (item['jumlah_dipinjam'] ?? 0) - 1;
    await _db.from('items').update(
        {'jumlah_dipinjam': newPinjam < 0 ? 0 : newPinjam}).eq('id', itemId);
  }

  Future<void> deleteChecklistItem(int rowId, int itemId) async {
    await _db.from('expedition_items').delete().eq('id', rowId);
    final item = await _db
        .from('items')
        .select('jumlah_dipinjam')
        .eq('id', itemId)
        .single();
    final newPinjam = (item['jumlah_dipinjam'] ?? 0) - 1;
    await _db.from('items').update(
        {'jumlah_dipinjam': newPinjam < 0 ? 0 : newPinjam}).eq('id', itemId);
  }

  Future<List<MaintenanceLog>> fetchMaintenance() async {
    final data = await _db
        .from('maintenance_logs')
        .select()
        .order('id', ascending: false);
    return (data as List).map((e) => MaintenanceLog.fromJson(e)).toList();
  }

  Future<void> addMaintenance(Map<String, dynamic> data) async =>
      await _db.from('maintenance_logs').insert(data);

  // --- LOGIN CASE-INSENSITIVE + AUTO-MIGRASI HASH PASSWORD ---
  Future<AppUser?> loginUser(String username, String password) async {
    final cleanUser = username.trim();
    final cleanPass = password.trim();
    final hashed = hashPassword(cleanPass);

    // Cari username tanpa mempedulikan huruf besar/kecil (ilike tanpa wildcard)
    final data = await _db
        .from('app_users')
        .select()
        .ilike('username', cleanUser)
        .maybeSingle();

    if (data == null) return null;

    final storedPass = (data['password'] ?? '').toString();
    if (storedPass == hashed) {
      return AppUser.fromJson(data);
    } else if (storedPass == cleanPass) {
      // Migrasi otomatis password lama (plain text) ke SHA-256
      await _db
          .from('app_users')
          .update({'password': hashed}).eq('id', data['id']);
      return AppUser.fromJson(data);
    }
    return null;
  }

  Future<void> registerUser(Map<String, dynamic> userData) async {
    if (userData['password'] != null) {
      userData['password'] = hashPassword(userData['password'].toString());
    }
    await _db.from('app_users').insert(userData);
  }

  Future<List<ActivityLog>> fetchActivityLogs() async {
    final data = await _db
        .from('activity_logs')
        .select()
        .order('id', ascending: false)
        .limit(100);
    return (data as List).map((e) => ActivityLog.fromJson(e)).toList();
  }

  Future<void> insertActivityLog(AppUser user, String aksi) async {
    await _db.from('activity_logs').insert({
      'nama_lengkap': user.namaLengkap,
      'nama_lapangan': user.namaLapangan,
      'angkatan': user.angkatan,
      'divisi': user.divisi,
      'aksi': aksi,
    });
  }

  Future<void> deleteActivityLog(int id) async {
    await _db.from('activity_logs').delete().eq('id', id);
  }

  Future<void> clearAllActivityLogs() async {
    await _db.from('activity_logs').delete().neq('id', 0);
  }

  // --- MANAJEMEN ANGGOTA (KHUSUS SUPER ADMIN) ---
  Future<List<AppUser>> fetchAllUsers() async {
    final data =
        await _db.from('app_users').select().order('id', ascending: true);
    return (data as List).map((e) => AppUser.fromJson(e)).toList();
  }

  Future<void> updateUserDivisionAndPassword(int userId, String divisi,
      {String? newPassword}) async {
    final Map<String, dynamic> updateData = {'divisi': divisi};
    if (newPassword != null && newPassword.trim().isNotEmpty) {
      updateData['password'] = hashPassword(newPassword.trim());
    }
    await _db.from('app_users').update(updateData).eq('id', userId);
  }

  Future<void> deleteUser(int userId) async {
    await _db.from('app_users').delete().eq('id', userId);
  }
}