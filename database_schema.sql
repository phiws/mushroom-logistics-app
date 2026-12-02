-- 1. Tabel Pengguna
CREATE TABLE IF NOT EXISTS app_users (
  id SERIAL PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  password TEXT NOT NULL,
  nama_lengkap TEXT NOT NULL,
  nama_lapangan TEXT NOT NULL,
  angkatan TEXT NOT NULL,
  divisi TEXT DEFAULT 'Anggota'
);

-- 2. Tabel Inventaris Alat
CREATE TABLE IF NOT EXISTS items (
  id SERIAL PRIMARY KEY,
  kode_barang TEXT UNIQUE NOT NULL,
  nama_barang TEXT NOT NULL,
  kategori TEXT NOT NULL,
  jumlah INT DEFAULT 1,
  jumlah_dipinjam INT DEFAULT 0,
  satuan TEXT DEFAULT 'unit',
  kondisi TEXT DEFAULT 'Baik',
  lokasi TEXT DEFAULT 'Gudang Sekret'
);

-- 3. Tabel Peminjaman
CREATE TABLE IF NOT EXISTS loans (
  id SERIAL PRIMARY KEY,
  item_id INT REFERENCES items(id) ON DELETE CASCADE,
  nama_peminjam TEXT NOT NULL,
  kegiatan TEXT NOT NULL,
  jaminan_sekret TEXT NOT NULL,
  foto_ktp TEXT,
  minus_awal TEXT DEFAULT 'Mulus / Aman',
  minus_pulang TEXT,
  petugas_penerima TEXT,
  tgl_pinjam TIMESTAMPTZ DEFAULT NOW(),
  tgl_kembali_rencana TIMESTAMPTZ,
  status TEXT DEFAULT 'Dipinjam'
);

-- 4. Tabel Ekspedisi & Checklist Alat
CREATE TABLE IF NOT EXISTS expeditions (
  id SERIAL PRIMARY KEY,
  nama_kegiatan TEXT NOT NULL,
  lokasi TEXT NOT NULL,
  ketua_tim TEXT NOT NULL,
  tgl_berangkat TEXT NOT NULL,
  tgl_pulang TEXT NOT NULL,
  catat_bhp TEXT
);

CREATE TABLE IF NOT EXISTS expedition_items (
  id SERIAL PRIMARY KEY,
  expedition_id INT REFERENCES expeditions(id) ON DELETE CASCADE,
  item_id INT REFERENCES items(id) ON DELETE CASCADE,
  pic_alat TEXT NOT NULL,
  catatan_awal TEXT,
  status_bawa TEXT DEFAULT 'Siap Bawa',
  kondisi_pulang TEXT
);

-- 5. Tabel Riwayat Perbaikan & Log Aktivitas
CREATE TABLE IF NOT EXISTS maintenance_logs (
  id SERIAL PRIMARY KEY,
  item_id INT REFERENCES items(id) ON DELETE CASCADE,
  kegiatan_maintenance TEXT NOT NULL,
  biaya INT DEFAULT 0,
  petugas TEXT NOT NULL,
  tgl_maintenance TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS activity_logs (
  id SERIAL PRIMARY KEY,
  nama_lengkap TEXT,
  nama_lapangan TEXT,
  angkatan TEXT,
  divisi TEXT,
  aksi TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. Fungsi Atomik Peminjaman, ACC, dan Pengembalian
CREATE OR REPLACE FUNCTION create_loan_atomic(
  p_item_id INT, p_nama_peminjam TEXT, p_kegiatan TEXT, p_jaminan_sekret TEXT,
  p_foto_ktp TEXT, p_minus_awal TEXT, p_petugas_penerima TEXT, p_tgl_kembali_rencana TIMESTAMPTZ
) RETURNS VOID AS $$
BEGIN
  INSERT INTO loans (item_id, nama_peminjam, kegiatan, jaminan_sekret, foto_ktp, minus_awal, petugas_penerima, status, tgl_kembali_rencana)
  VALUES (p_item_id, p_nama_peminjam, p_kegiatan, p_jaminan_sekret, p_foto_ktp, p_minus_awal, p_petugas_penerima, 'Dipinjam', p_tgl_kembali_rencana);
  UPDATE items SET jumlah_dipinjam = COALESCE(jumlah_dipinjam, 0) + 1 WHERE id = p_item_id;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION approve_loan_atomic(p_loan_id INT, p_item_id INT, p_petugas TEXT) RETURNS VOID AS $$
BEGIN
  UPDATE loans SET status = 'Dipinjam', petugas_penerima = p_petugas WHERE id = p_loan_id AND status = 'Menunggu ACC';
  IF FOUND THEN UPDATE items SET jumlah_dipinjam = COALESCE(jumlah_dipinjam, 0) + 1 WHERE id = p_item_id; END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION return_loan_atomic(p_loan_id INT, p_item_id INT, p_minus_pulang TEXT) RETURNS VOID AS $$
BEGIN
  UPDATE loans SET status = 'Dikembalikan', minus_pulang = p_minus_pulang WHERE id = p_loan_id AND status = 'Dipinjam';
  IF FOUND THEN UPDATE items SET jumlah_dipinjam = GREATEST(COALESCE(jumlah_dipinjam, 0) - 1, 0) WHERE id = p_item_id; END IF;
END;
$$ LANGUAGE plpgsql;
