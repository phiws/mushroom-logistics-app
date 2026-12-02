class AppUser {
  final int id;
  final String username;
  final String namaLengkap;
  final String namaLapangan;
  final String angkatan;
  final String divisi;

  AppUser({
    required this.id,
    required this.username,
    required this.namaLengkap,
    required this.namaLapangan,
    required this.angkatan,
    required this.divisi,
  });

  bool get isSuperAdmin => divisi.toLowerCase() == 'super admin';
  bool get isLogistik => divisi.toLowerCase() == 'logistik' || isSuperAdmin;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'],
        username: j['username'] ?? '',
        namaLengkap: j['nama_lengkap'] ?? '',
        namaLapangan: j['nama_lapangan'] ?? '',
        angkatan: j['angkatan'] ?? '',
        divisi: j['divisi'] ?? 'Anggota',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'nama_lengkap': namaLengkap,
        'nama_lapangan': namaLapangan,
        'angkatan': angkatan,
        'divisi': divisi,
      };
}

class ActivityLog {
  final int id;
  final String namaLengkap;
  final String namaLapangan;
  final String angkatan;
  final String divisi;
  final String aksi;
  final DateTime? createdAt;

  ActivityLog({
    required this.id,
    required this.namaLengkap,
    required this.namaLapangan,
    required this.angkatan,
    required this.divisi,
    required this.aksi,
    this.createdAt,
  });

  factory ActivityLog.fromJson(Map<String, dynamic> j) => ActivityLog(
        id: j['id'],
        namaLengkap: j['nama_lengkap'] ?? '',
        namaLapangan: j['nama_lapangan'] ?? '',
        angkatan: j['angkatan'] ?? '',
        divisi: j['divisi'] ?? '',
        aksi: j['aksi'] ?? '',
        createdAt: j['created_at'] != null
            ? DateTime.tryParse(j['created_at'].toString())?.toLocal()
            : null,
      );
}

class Item {
  final int id;
  final String kodeBarang;
  final String namaBarang;
  final String kategori;
  final int jumlah;
  final int jumlahDipinjam;
  final String satuan;
  final String kondisi;
  final String lokasi;

  Item({
    required this.id,
    required this.kodeBarang,
    required this.namaBarang,
    required this.kategori,
    required this.jumlah,
    this.jumlahDipinjam = 0,
    required this.satuan,
    required this.kondisi,
    required this.lokasi,
  });

  int get stokTersedia =>
      (jumlah - jumlahDipinjam) < 0 ? 0 : (jumlah - jumlahDipinjam);
  bool get isTersedia => stokTersedia > 0;
  bool get isDipinjam => jumlahDipinjam > 0;

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        id: j['id'],
        kodeBarang: j['kode_barang'] ?? '-',
        namaBarang: j['nama_barang'] ?? '-',
        kategori: j['kategori'] ?? 'Umum',
        jumlah: j['jumlah'] ?? 1,
        jumlahDipinjam: j['jumlah_dipinjam'] ?? 0,
        satuan: j['satuan'] ?? 'unit',
        kondisi: j['kondisi'] ?? 'Baik',
        lokasi: j['lokasi'] ?? 'Gudang Sekret',
      );
}

class Loan {
  final int id;
  final int itemId;
  final String namaPeminjam;
  final String kegiatan;
  final String jaminanSekret;
  final String? fotoKtp;
  final String minusAwal;
  final String? minusPulang;
  final String petugasPenerima;
  final DateTime? tglPinjam;
  final DateTime? tglKembaliRencana;
  final String status;

  Loan({
    required this.id,
    required this.itemId,
    required this.namaPeminjam,
    required this.kegiatan,
    required this.jaminanSekret,
    this.fotoKtp,
    required this.minusAwal,
    this.minusPulang,
    required this.petugasPenerima,
    this.tglPinjam,
    this.tglKembaliRencana,
    required this.status,
  });

  /// Sisa hari hingga tenggat (0 = Hari-H, 1..2 = H-2, < 0 = Terlambat)
  int? get sisaHariTenggat {
    if (tglKembaliRencana == null || status != 'Dipinjam') return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(tglKembaliRencana!.year, tglKembaliRencana!.month,
        tglKembaliRencana!.day);
    return due.difference(today).inDays;
  }

  bool get isDueToday => sisaHariTenggat == 0;
  bool get isDueSoonH2 =>
      sisaHariTenggat != null && sisaHariTenggat! > 0 && sisaHariTenggat! <= 2;
  bool get isOverdue => sisaHariTenggat != null && sisaHariTenggat! < 0;

  factory Loan.fromJson(Map<String, dynamic> j) => Loan(
        id: j['id'],
        itemId: j['item_id'],
        namaPeminjam: j['nama_peminjam'] ?? '-',
        kegiatan: j['kegiatan'] ?? '-',
        jaminanSekret: j['jaminan_sekret'] ?? '-',
        fotoKtp: j['foto_ktp'],
        minusAwal: j['minus_awal'] ?? 'Mulus / Aman',
        minusPulang: j['minus_pulang'],
        petugasPenerima: j['petugas_penerima'] ?? '-',
        tglPinjam: j['tgl_pinjam'] != null
            ? DateTime.tryParse(j['tgl_pinjam'].toString())?.toLocal()
            : null,
        tglKembaliRencana: j['tgl_kembali_rencana'] != null
            ? DateTime.tryParse(j['tgl_kembali_rencana'].toString())?.toLocal()
            : null,
        status: j['status'] ?? 'Dipinjam',
      );
}

class Expedition {
  final int id;
  final String namaKegiatan;
  final String lokasi;
  final String ketuaTim;
  final String tglBerangkat;
  final String tglPulang;
  final String? catatBhp;

  Expedition({
    required this.id,
    required this.namaKegiatan,
    required this.lokasi,
    required this.ketuaTim,
    required this.tglBerangkat,
    required this.tglPulang,
    this.catatBhp,
  });

  factory Expedition.fromJson(Map<String, dynamic> j) => Expedition(
        id: j['id'],
        namaKegiatan: j['nama_kegiatan'] ?? '-',
        lokasi: j['lokasi'] ?? '-',
        ketuaTim: j['ketua_tim'] ?? '-',
        tglBerangkat: j['tgl_berangkat'] ?? '',
        tglPulang: j['tgl_pulang'] ?? '',
        catatBhp: j['catat_bhp'],
      );
}

class ExpeditionItem {
  final int id;
  final int expeditionId;
  final int itemId;
  final String picAlat;
  final String? catatanAwal;
  final String statusBawa;
  final String? kondisiPulang;

  ExpeditionItem({
    required this.id,
    required this.expeditionId,
    required this.itemId,
    required this.picAlat,
    this.catatanAwal,
    required this.statusBawa,
    this.kondisiPulang,
  });

  factory ExpeditionItem.fromJson(Map<String, dynamic> j) => ExpeditionItem(
        id: j['id'],
        expeditionId: j['expedition_id'],
        itemId: j['item_id'],
        picAlat: j['pic_alat'] ?? j['pj_peralatan'] ?? '-',
        catatanAwal: j['catatan_awal'],
        statusBawa: j['status_bawa'] ?? 'Siap Bawa',
        kondisiPulang: j['kondisi_pulang'],
      );
}

class MaintenanceLog {
  final int id;
  final int itemId;
  final String kegiatanMaintenance;
  final int biaya;
  final String petugas;
  final DateTime? tglMaintenance;

  MaintenanceLog({
    required this.id,
    required this.itemId,
    required this.kegiatanMaintenance,
    required this.biaya,
    required this.petugas,
    this.tglMaintenance,
  });

  factory MaintenanceLog.fromJson(Map<String, dynamic> j) => MaintenanceLog(
        id: j['id'],
        itemId: j['item_id'],
        kegiatanMaintenance: j['kegiatan_maintenance'] ?? '-',
        biaya: j['biaya'] ?? 0,
        petugas: j['petugas'] ?? '-',
        tglMaintenance: j['tgl_maintenance'] != null
            ? DateTime.tryParse(j['tgl_maintenance'].toString())?.toLocal()
            : null,
      );
}