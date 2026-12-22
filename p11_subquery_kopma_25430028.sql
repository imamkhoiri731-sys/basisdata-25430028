-- =====================================================================
-- p11_subquery_kopma_25430028.sql  |  Modul 11: Subquery dan Operasi Himpunan
-- NIM 25430028
-- Basis data : kopma_dumy (berkas data dari dosen, 30 nota, 30 anggota, 30 barang)
-- Catatan    : angka "hasil diharapkan" berasal dari data ini, bukan dari
--              contoh di buku (75 nota); mis. Wafer Cokelat di data ini
--              sudah pernah terjual.
-- Jalankan dari dalam MariaDB, bagian demi bagian.
-- =====================================================================
USE kopma_dumy;

-- Mode ketat berlaku untuk sesi ini saja; ulangi setelah
-- "No connection. Trying to reconnect..."
SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');

-- ---------------------------------------------------------------------
-- D.1 Subquery skalar: barang berharga di atas rata-rata
-- Hasil diharapkan : 9 baris (rata-rata harga Rp6.783,33)
--   Kertas HVS A4 (rim) 55000 | Spidol Papan 9000 | Yogurt Botol 9000 |
--   Pisang Sale 8000 | Kopi Susu Kaleng 8000 | Stabilo 7500 |
--   Keripik Singkong 7000 | Minuman Isotonik 7000 | Air Mineral 1500 7000
-- ---------------------------------------------------------------------
SELECT kode_barang, nama_barang, harga_jual_barang
FROM barang
WHERE harga_jual_barang > (SELECT AVG(harga_jual_barang) FROM barang)
ORDER BY harga_jual_barang DESC;

-- ---------------------------------------------------------------------
-- D.2 NOT IN dibandingkan NOT EXISTS (anggota yang tidak pernah berbelanja)
-- ---------------------------------------------------------------------
-- Cara 1: NOT IN. Hasil diharapkan: Empty set (0 baris), karena penjualan.id_anggota
-- berisi 6 nilai NULL (nota pembeli umum) sehingga perbandingan menjadi UNKNOWN.
SELECT no_anggota, nama_anggota FROM anggota
WHERE id_anggota NOT IN (SELECT id_anggota FROM penjualan);

-- Cara 2: NOT EXISTS. Hasil diharapkan: 13 baris
--   A-0503, A-0504, A-0507, A-0509, A-0511, A-0516, A-0519,
--   A-0522, A-0525, A-0527, A-0528, A-0529, A-0530
SELECT a.no_anggota, a.nama_anggota, a.status_anggota FROM anggota a
WHERE NOT EXISTS (SELECT 1 FROM penjualan p WHERE p.id_anggota = a.id_anggota);

-- Titik Analisis 1: nota tanpa anggota. Hasil diharapkan: 6
SELECT COUNT(*) AS nota_tanpa_anggota
FROM penjualan
WHERE id_anggota IS NULL;

-- Perbaikan Cara 1 tanpa mengganti NOT IN (NULL disingkirkan dari daftar).
-- Hasil diharapkan: 13 baris, sama dengan Cara 2.
SELECT no_anggota, nama_anggota FROM anggota
WHERE id_anggota NOT IN (SELECT id_anggota FROM penjualan WHERE id_anggota IS NOT NULL);

-- ---------------------------------------------------------------------
-- D.3 Tabel turunan: rata-rata total per nota
-- Hasil diharapkan : rata_nota = 23800
-- ---------------------------------------------------------------------
SELECT ROUND(AVG(t.total), 0) AS rata_nota
FROM (SELECT d.id_penjualan, SUM(d.qty_detail_penjualan *
d.harga_satuan_detail_penjualan) AS total
      FROM detail_penjualan d GROUP BY d.id_penjualan) AS t;

-- Titik Analisis 2: pembanding, AVG langsung pada baris detail (60 baris).
-- Hasil diharapkan : 11900 (714000 / 60), bukan 23800 (714000 / 30 nota)
SELECT ROUND(AVG(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan), 0) AS rata_langsung
FROM detail_penjualan d;

-- ---------------------------------------------------------------------
-- D.4 Operasi himpunan
-- INTERSECT : barang yang pernah dibeli dari pemasok dan pernah terjual
--   Hasil diharapkan : 19 baris (id 1, 3, 4, 5, 6, 8, 10, 11, 12, 13, 14,
--   15, 17, 18, 20, 21, 23, 24, 26)
-- ---------------------------------------------------------------------
SELECT id_barang FROM detail_pembelian
INTERSECT
SELECT id_barang FROM detail_penjualan;

-- EXCEPT : barang yang dibeli tetapi belum pernah terjual
--   Hasil diharapkan : 6 baris (id 2, 9, 19, 25, 28, 30), sama dengan
--   barang yang belum terjual pada hasil LEFT JOIN di Modul 10.
SELECT id_barang FROM detail_pembelian
EXCEPT
SELECT id_barang FROM detail_penjualan;

-- ---------------------------------------------------------------------
-- Latihan E (ditambahkan setelah latihan dikerjakan)
-- E.1 : INTERSECT diulang memakai IN dan EXISTS (tiga versi, baris sama)
-- E.2 : daftar kontak anggota dan pemasok dengan UNION ALL, urut nama
-- ---------------------------------------------------------------------