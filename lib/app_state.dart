import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'supabase_service.dart';
import 'utils/notification_service.dart';

class AppState extends ChangeNotifier {
  final SupabaseService _service = SupabaseService();
  static const _sessionKey = 'kbm_logged_in_user_v1';

  AppUser? currentUser;
  bool isInitializingAuth = true;
  bool isLoading = true;
  DateTime? _lastSyncTime;

  AppState() {
    restoreSession();
  }

  bool get isAdmin => currentUser?.isLogistik ?? false;
  bool get isSuperAdmin => currentUser?.isSuperAdmin ?? false;

  List<Item> items = [];
  List<Loan> loans = [];
  List<Expedition> expeditions = [];
  List<MaintenanceLog> maintenanceLogs = [];
  List<ActivityLog> activityLogs = [];
  List<AppUser> allUsers = [];

  List<Item>? _cachedFilteredItems;
  List<Loan>? _cachedFilteredLoans;
  List<MaintenanceLog>? _cachedFilteredMaintenance;
  List<ActivityLog>? _cachedFilteredLogs;

  String filterKategori = 'Semua';
  String filterSort = 'oldest';

  String searchQuery = '';
  String searchLoan = '';
  String searchMaint = '';

  String filterLogType = 'Semua';
  String searchLogQuery = '';

  void _invalidateItemCache() => _cachedFilteredItems = null;
  void _invalidateLoanCache() => _cachedFilteredLoans = null;
  void _invalidateMaintCache() => _cachedFilteredMaintenance = null;
  void _invalidateLogCache() => _cachedFilteredLogs = null;

  String get autoPetugasName {
    if (currentUser == null) return '-';
    return '${currentUser!.namaLapangan} (${currentUser!.divisi})';
  }

  int get pendingLoansCount =>
      loans.where((l) => l.status == 'Menunggu ACC').length;

  /// Peminjaman yang mendekati tenggat (H-2 / H-1)
  List<Loan> get dueSoonLoans =>
      loans.where((l) => l.isDueSoonH2).toList();

  /// Peminjaman yang jatuh tempo HARI INI atau sudah terlewat
  List<Loan> get dueTodayOrOverdueLoans =>
      loans.where((l) => l.isDueToday || l.isOverdue).toList();

  Future<void> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_sessionKey);
      if (raw != null && raw.isNotEmpty) {
        currentUser = AppUser.fromJson(jsonDecode(raw));
        isInitializingAuth = false;
        notifyListeners();
        await loadAll();
        return;
      }
    } catch (e) {
      debugPrint('Gagal memulihkan sesi: $e');
    }
    isInitializingAuth = false;
    isLoading = false;
    notifyListeners();
  }

  Future<void> _saveSession(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<bool> login(String username, String password) async {
    try {
      final user = await _service.loginUser(username, password);
      if (user != null) {
        currentUser = user;
        await _saveSession(user);
        await _service.insertActivityLog(
            user, 'Login ke dalam sistem sebagai ${user.divisi}');
        await loadAll();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Login error: $e');
      return false;
    }
  }

  Future<String?> register({
    required String username,
    required String password,
    required String namaLengkap,
    required String namaLapangan,
    required String angkatan,
    required String divisi,
  }) async {
    if (!isSuperAdmin) {
      return 'Akses ditolak: Hanya Super Admin yang dapat menambah akun.';
    }
    try {
      await _service.registerUser({
        'username': username.trim(),
        'password': password.trim(),
        'nama_lengkap': namaLengkap.trim(),
        'nama_lapangan': namaLapangan.trim(),
        'angkatan': angkatan.trim(),
        'divisi': divisi,
      });
      await logAction(
          'Super Admin menambahkan akun baru: "$namaLapangan" (Divisi $divisi)');
      await loadAllUsers();
      return null;
    } catch (e) {
      return 'Gagal membuat akun (Username mungkin sudah dipakai)';
    }
  }

  Future<void> logout() async {
    if (currentUser != null) {
      await _service.insertActivityLog(
          currentUser!, 'Logout / keluar dari sistem');
    }
    await _clearSession();
    currentUser = null;
    notifyListeners();
  }

  Future<void> logAction(String aksi) async {
    if (currentUser == null) return;
    try {
      await _service.insertActivityLog(currentUser!, aksi);
      activityLogs = await _service.fetchActivityLogs();
      _invalidateLogCache();
    } catch (e) {
      debugPrint('Log error: $e');
    }
  }

  Future<void> deleteActivityLog(int id) async {
    if (!isSuperAdmin) return;
    await _service.deleteActivityLog(id);
    await loadActivityLogs();
  }

  Future<void> clearAllActivityLogs() async {
    if (!isSuperAdmin) return;
    await _service.clearAllActivityLogs();
    await loadActivityLogs();
  }

  Future<void> loadAll() async {
    isLoading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        _service.fetchItems(),
        _service.fetchAllActiveAndPendingLoans(),
        _service.fetchExpeditions(),
        _service.fetchMaintenance(),
        _service.fetchActivityLogs(),
      ]);

      items = results[0] as List<Item>;
      loans = results[1] as List<Loan>;
      expeditions = results[2] as List<Expedition>;
      maintenanceLogs = results[3] as List<MaintenanceLog>;
      activityLogs = results[4] as List<ActivityLog>;

      _invalidateItemCache();
      _invalidateLoanCache();
      _invalidateMaintCache();
      _invalidateLogCache();
      _lastSyncTime = DateTime.now();

      await NotificationService.syncLoanReminders(loans, items, isAdmin);
    } catch (e) {
      debugPrint('LoadAll error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncAllSilent({bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _lastSyncTime != null &&
        now.difference(_lastSyncTime!).inSeconds < 30) {
      return;
    }
    _lastSyncTime = now;
    try {
      final results = await Future.wait([
        _service.fetchItems(),
        _service.fetchAllActiveAndPendingLoans(),
        _service.fetchExpeditions(),
        _service.fetchMaintenance(),
        _service.fetchActivityLogs(),
      ]);

      items = results[0] as List<Item>;
      loans = results[1] as List<Loan>;
      expeditions = results[2] as List<Expedition>;
      maintenanceLogs = results[3] as List<MaintenanceLog>;
      activityLogs = results[4] as List<ActivityLog>;

      _invalidateItemCache();
      _invalidateLoanCache();
      _invalidateMaintCache();
      _invalidateLogCache();

      await NotificationService.syncLoanReminders(loans, items, isAdmin);
      notifyListeners();
    } catch (e) {
      debugPrint('Sync error: $e');
    }
  }

  Future<void> loadItems() async {
    try {
      items = await _service.fetchItems();
      _invalidateItemCache();
      notifyListeners();
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> loadLoans() async {
    try {
      loans = await _service.fetchAllActiveAndPendingLoans();
      _invalidateLoanCache();
      await NotificationService.syncLoanReminders(loans, items, isAdmin);
      notifyListeners();
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> loadExpeditions() async {
    try {
      expeditions = await _service.fetchExpeditions();
      notifyListeners();
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> loadMaintenance() async {
    try {
      maintenanceLogs = await _service.fetchMaintenance();
      _invalidateMaintCache();
      notifyListeners();
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> loadActivityLogs() async {
    try {
      activityLogs = await _service.fetchActivityLogs();
      _invalidateLogCache();
      notifyListeners();
    } catch (e) {
      debugPrint('$e');
    }
  }

  void setFilterKategori(String v) {
    if (filterKategori == v) return;
    filterKategori = v;
    _invalidateItemCache();
    notifyListeners();
  }

  void setFilterSort(String v) {
    if (filterSort == v) return;
    filterSort = v;
    _invalidateItemCache();
    notifyListeners();
  }

  void setSearchQuery(String q) {
    if (searchQuery == q) return;
    searchQuery = q;
    _invalidateItemCache();
    notifyListeners();
  }

  void setSearchLoan(String q) {
    if (searchLoan == q) return;
    searchLoan = q;
    _invalidateLoanCache();
    notifyListeners();
  }

  void setSearchMaint(String q) {
    if (searchMaint == q) return;
    searchMaint = q;
    _invalidateMaintCache();
    notifyListeners();
  }

  void setFilterLogType(String type) {
    if (filterLogType == type) return;
    filterLogType = type;
    _invalidateLogCache();
    notifyListeners();
  }

  void setSearchLogQuery(String q) {
    if (searchLogQuery == q) return;
    searchLogQuery = q;
    _invalidateLogCache();
    notifyListeners();
  }

  List<Item> get filteredItems {
    if (_cachedFilteredItems != null) return _cachedFilteredItems!;
    List<Item> result = List<Item>.from(items);
    if (filterKategori != 'Semua') {
      result = result.where((i) => i.kategori == filterKategori).toList();
    }
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      result = result
          .where((i) =>
              i.namaBarang.toLowerCase().contains(q) ||
              i.kodeBarang.toLowerCase().contains(q))
          .toList();
    }
    result.sort((a, b) => filterSort == 'oldest'
        ? a.kodeBarang.compareTo(b.kodeBarang)
        : b.kodeBarang.compareTo(a.kodeBarang));
    _cachedFilteredItems = result;
    return result;
  }

  List<Loan> get filteredLoans {
    if (_cachedFilteredLoans != null) return _cachedFilteredLoans!;
    if (searchLoan.isEmpty) {
      _cachedFilteredLoans = loans;
      return loans;
    }
    final q = searchLoan.toLowerCase();
    _cachedFilteredLoans = loans
        .where((l) =>
            l.namaPeminjam.toLowerCase().contains(q) ||
            l.kegiatan.toLowerCase().contains(q))
        .toList();
    return _cachedFilteredLoans!;
  }

  List<MaintenanceLog> get filteredMaintenance {
    if (_cachedFilteredMaintenance != null) return _cachedFilteredMaintenance!;
    if (searchMaint.isEmpty) {
      _cachedFilteredMaintenance = maintenanceLogs;
      return maintenanceLogs;
    }
    final q = searchMaint.toLowerCase();
    _cachedFilteredMaintenance = maintenanceLogs
        .where((m) =>
            m.kegiatanMaintenance.toLowerCase().contains(q) ||
            m.petugas.toLowerCase().contains(q))
        .toList();
    return _cachedFilteredMaintenance!;
  }

  List<ActivityLog> get filteredLogs {
    if (_cachedFilteredLogs != null) return _cachedFilteredLogs!;
    _cachedFilteredLogs = activityLogs.where((log) {
      final aksiLower = log.aksi.toLowerCase();
      bool matchType = true;
      if (filterLogType == 'Login') {
        matchType = aksiLower.contains('login') || aksiLower.contains('logout');
      } else if (filterLogType == 'Barang') {
        matchType =
            aksiLower.contains('barang') || aksiLower.contains('maintenance');
      } else if (filterLogType == 'Peminjaman') {
        matchType = aksiLower.contains('peminjaman') ||
            aksiLower.contains('pengembalian') ||
            aksiLower.contains('acc');
      }

      bool matchSearch = true;
      if (searchLogQuery.isNotEmpty) {
        final q = searchLogQuery.toLowerCase();
        matchSearch = log.namaLengkap.toLowerCase().contains(q) ||
            log.namaLapangan.toLowerCase().contains(q) ||
            log.divisi.toLowerCase().contains(q) ||
            aksiLower.contains(q);
      }
      return matchType && matchSearch;
    }).toList();
    return _cachedFilteredLogs!;
  }

  int get totalItems => items.length;
  int get layakItems =>
      items.where((i) => i.kondisi.toLowerCase().contains('baik')).length;
  int get rusakItems =>
      items.where((i) => !i.kondisi.toLowerCase().contains('baik')).length;
  int get dipinjamItems => items.where((i) => i.jumlahDipinjam > 0).length;

  Future<String?> uploadKtp(Uint8List bytes) async =>
      await _service.uploadKtp(bytes);

  Future<void> saveItem(Map<String, dynamic> data, {int? editId}) async {
    if (editId != null) {
      await _service.updateItem(editId, data);
      await logAction('Mengubah data barang: ${data['nama_barang']}');
    } else {
      await _service.insertItem(data);
      await logAction(
          'Menambahkan barang baru: ${data['nama_barang']} (${data['jumlah']}${data['satuan']})');
    }
    await loadItems();
  }

  Future<void> deleteItem(int id) async {
    final target = items.where((e) => e.id == id).firstOrNull;
    await _service.deleteItem(id);
    await logAction('Menghapus barang: ${target?.namaBarang ?? 'ID $id'}');
    await loadItems();
  }

  Future<void> createLoan(Map<String, dynamic> data) async {
    await _service.createLoan(data);
    await logAction(
        'Mencatat peminjaman alat oleh ${data['nama_peminjam']} (${data['kegiatan']})');
    await syncAllSilent(force: true);
  }

  Future<void> requestLoan(Map<String, dynamic> data) async {
    await _service.requestLoanOnly(data);
    await logAction(
        'Mengajukan peminjaman alat untuk kegiatan: ${data['kegiatan']}');
    await loadLoans();
  }

  Future<void> approveLoan(int loanId, int itemId) async {
    if (!isAdmin) return;
    await _service.approveLoan(loanId, itemId, autoPetugasName);
    await logAction('Menyetujui (ACC) peminjaman alat (Loan #$loanId)');
    await syncAllSilent(force: true);
  }

  Future<void> rejectLoan(Loan loan) async {
    if (!isAdmin) return;
    await _service.rejectLoan(loan.id, autoPetugasName,
        fotoKtpUrl: loan.fotoKtp);
    await logAction('Menolak pengajuan peminjaman (Loan #${loan.id})');
    await loadLoans();
  }

  Future<void> returnLoan(Loan loan, String minusPulang) async {
    await _service.returnLoan(loan.id, loan.itemId, minusPulang,
        fotoKtpUrl: loan.fotoKtp);
    await logAction(
        'Memproses pengembalian alat (Loan #${loan.id} - Kondisi:$minusPulang) & menghapus foto jaminan');
    await syncAllSilent(force: true);
  }

  Future<void> createExpedition(Map<String, dynamic> data) async {
    await _service.createExpedition(data);
    await logAction('Membuat jadwal ekspedisi: ${data['nama_kegiatan']}');
    await loadExpeditions();
  }

  Future<void> deleteExpedition(int id) async {
    await _service.deleteExpedition(id);
    await logAction('Menghapus data ekspedisi #$id');
    await loadExpeditions();
  }

  Future<List<ExpeditionItem>> getChecklist(int expId) =>
      _service.fetchChecklist(expId);

  Future<void> addChecklistItem(Map<String, dynamic> data) async {
    await _service.addChecklistItem(data);
    await logAction(
        'Menambahkan alat ke checklist ekspedisi #${data['expedition_id']}');
    await loadItems();
  }

  Future<void> toggleChecklistStatus(int rowId, String status) async {
    await _service.updateChecklistStatus(rowId, status);
    await logAction('Mengubah status checklist #$rowId menjadi $status');
  }

  Future<void> returnChecklistItem(
      int rowId, int itemId, String kondisi) async {
    await _service.returnChecklistItem(rowId, itemId, kondisi);
    await logAction('Mengembalikan alat ekspedisi #$rowId ($kondisi)');
    await loadItems();
  }

  Future<void> deleteChecklistItem(int rowId, int itemId) async {
    await _service.deleteChecklistItem(rowId, itemId);
    await logAction('Menghapus alat dari checklist ekspedisi #$rowId');
    await loadItems();
  }

  Future<void> addMaintenance(Map<String, dynamic> data) async {
    await _service.addMaintenance(data);
    await logAction('Mencatat maintenance: ${data['kegiatan_maintenance']}');
    await loadMaintenance();
  }

  Future<void> loadAllUsers() async {
    if (!isSuperAdmin) return;
    try {
      allUsers = await _service.fetchAllUsers();
      notifyListeners();
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> updateMember(int userId, String namaLapangan, String newDivisi,
      {String? newPassword}) async {
    if (!isSuperAdmin) return;
    await _service.updateUserDivisionAndPassword(userId, newDivisi,
        newPassword: newPassword);
    await logAction(
        'Super Admin mengubah divisi/password "$namaLapangan" menjadi $newDivisi');
    await loadAllUsers();
  }

  Future<void> deleteMember(int userId, String namaLapangan) async {
    if (!isSuperAdmin) return;
    await _service.deleteUser(userId);
    await logAction('Super Admin menghapus akun anggota "$namaLapangan"');
    await loadAllUsers();
  }

  String generateNextCode(String kategori) {
    String prefix = 'BRG';
    if (kategori == 'Peralatan Sekret') {
      prefix = 'SKR';
    } else if (kategori == 'Panjat Tebing') {
      prefix = 'PJT';
    } else if (kategori == 'Caving') {
      prefix = 'CVG';
    } else if (kategori == 'Rafting') {
      prefix = 'RFT';
    } else if (kategori == 'Gunung Hutan') {
      prefix = 'GH';
    }

    int maxNum = 0;
    for (final item in items.where((i) => i.kategori == kategori)) {
      final m = RegExp(r'(\d+)$').firstMatch(item.kodeBarang);
      if (m != null) {
        final n = int.tryParse(m.group(1)!) ?? 0;
        if (n > maxNum) maxNum = n;
      }
    }
    return '$prefix-${(maxNum + 1).toString().padLeft(3, '0')}';
  }
}