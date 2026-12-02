# 🍄 Mushroom Logistics App — Korsa Beruang Merah

Sistem manajemen logistik, inventaris peralatan operasional, peminjaman, dan checklist ekspedisi multiplatform (**Web Responsive & Android**) untuk **MAPALA UTY (Korsa Beruang Merah)** berbasis Flutter dan Supabase[cite: 1, 2].

---

## ✨ Fitur Utama

- **📦 Manajemen Katalog & Inventaris Alat:**
  - Pelacakan stok tersedia secara *real-time*, kondisi fisik alat, kategori divisi (*Gunung Hutan, Panjat Tebing, Caving, Rafting, Peralatan Sekret*), serta lokasi penyimpanan[cite: 2].
  - Penomoran kode barang otomatis berdasarkan kategori[cite: 2].
- **🔄 Peminjaman & Persetujuan (ACC) Logistik:**
  - Alur pengajuan peminjaman oleh anggota/divisi dan persetujuan oleh pengurus Logistik[cite: 2].
  - Transaksi stok atomik menggunakan PostgreSQL RPC (`create_loan_atomic`, `approve_loan_atomic`, `return_loan_atomic`) untuk mencegah selisih atau bentrok jumlah stok (*race condition*)[cite: 2].
  - Pencatatan kondisi awal saat pinjam dan kondisi akhir saat pengembalian[cite: 1, 2].
- **🪪 Foto Jaminan KTP Otomatis & Privasi Terjaga:**
  - Pengambilan foto jaminan KTP/KTM langsung dari kamera maupun galeri perangkat[cite: 2].
  - Kompresi ukuran gambar otomatis sebelum diunggah ke server untuk menghemat kuota penyimpanan[cite: 2].
  - Penghapusan otomatis file foto jaminan dari Supabase Storage segera setelah alat dikonfirmasi kembali[cite: 1, 2].
- **⏰ Pengingat Tenggat H-2 & Standby Hari-H:**
  - Penjadwalan tanggal rencana pengembalian beserta indikator status (**H-2**, **Deadline Hari Ini**, **Terlambat**)[cite: 2].
  - Notifikasi terjadwal di perangkat Android serta banner peringatan khusus bagi pengurus Logistik agar bersiap *standby* di sekretariat pada hari tenggat[cite: 2].
- **🏔️ Checklist Ekspedisi & Riwayat Perawatan:**
  - Pencatatan daftar alat bawaan kegiatan lapangan beserta PIC masing-masing alat[cite: 1, 2].
  - Pencatatan riwayat perbaikan (*maintenance*) dan estimasi biaya perawatan alat[cite: 1, 2].
- **📊 Ekspor Laporan & Log Aktivitas:**
  - Ekspor data katalog, peminjaman, dan riwayat perbaikan ke format **Excel (`.xlsx`)** dan **PDF**[cite: 1, 2].
  - Audit *log* aktivitas pengguna dan manajemen hak akses (*Super Admin*, *Logistik*, dan *Anggota*)[cite: 1, 2].

---

## Teknologi yang Digunakan

- **Framework:** Flutter (Dart SDK >= 3.0.0 — Android & Web Responsive)
- **Backend & Database:** Supabase (PostgreSQL, Storage, RPC Functions)[cite: 1, 2]
- **State Management:** Provider[cite: 1]
- **Keamanan & Lokal:** SHA-256 Password Hashing, SharedPreferences, Flutter Image Compress, Flutter Local Notifications[cite: 2]
- **Pelaporan:** `excel`, `pdf`, `printing`, `share_plus`[cite: 1]

---
