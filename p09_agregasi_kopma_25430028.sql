-- =====================================================================
-- p09_agregasi_kopma_25430028.sql  |  Modul 9: Agregat dan GROUP BY
-- NIM 25430028
-- Basis data : kopma_dumy (hasil muat berkas data dari dosen, 30 nota,
--              1 September - 27 Oktober 2026)
-- Prasyarat  : berkas dosen sudah dimuat ke kopma_dumy
-- Cara pakai : jalankan dari dalam MariaDB, bagian demi bagian
-- Catatan    : angka "hasil diharapkan" di bawah berasal dari data dosen
--              ini (30 nota), bukan dari angka contoh di buku (75 nota).
-- Kode KI    : KI-01 = omzet harian dan bulanan (sesuai Modul 9).
--              Untuk kueri lain, cocokkan dengan p02_kebutuhan_data_kopma_25430028.md.
-- =====================================================================
USE kopma_dumy;

-- ---------------------------------------------------------------------
-- Langkah 1-2: mode ketat (berlaku untuk sesi ini saja) dan cek data
-- Ulangi SET SESSION setiap membuka sesi baru atau setelah
-- muncul "No connection. Trying to reconnect..."
-- ---------------------------------------------------------------------
SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');
SELECT @@sql_mode;
-- Hasil diharapkan: mengandung ONLY_FULL_GROUP_BY

-- Hasil diharapkan: nota = 30, awal = 2026-09-01 08:00:00, akhir = 2026-10-27 09:13:00
SELECT COUNT(*) AS nota,
       MIN(tgl_penjualan) AS awal,
       MAX(tgl_penjualan) AS akhir
FROM penjualan;

-- ---------------------------------------------------------------------
-- Langkah 3: total satu nota
-- Hasil diharapkan: PJ-2609-0001 -> jumlah 10500.00
-- (bayar_penjualan 20000 = uang dibayar, selisih 9500 = kembalian)
-- ---------------------------------------------------------------------
SELECT p.no_nota_penjualan,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS jumlah
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
WHERE p.no_nota_penjualan = 'PJ-2609-0001'
GROUP BY p.id_penjualan, p.no_nota_penjualan;

-- Titik Analisis 1: sengaja salah (no_nota_penjualan tidak ada di GROUP BY).
-- Hasil diharapkan: ERROR 1055 ... isn't in GROUP BY. Dibiarkan sebagai
-- komentar agar skrip tidak berhenti; hapus tanda -- untuk mencobanya.
-- SELECT p.no_nota_penjualan,
--        SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS jumlah
-- FROM penjualan p
-- JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
-- WHERE p.no_nota_penjualan = 'PJ-2609-0001'
-- GROUP BY p.id_penjualan;

-- ---------------------------------------------------------------------
-- Langkah 4: KI-01 omzet harian minggu pertama September, dengan ROLLUP
-- Hasil diharapkan:
--   2026-09-01  1 nota  10500
--   2026-09-02  2 nota  59000
--   2026-09-04  1 nota  14000
--   2026-09-07  1 nota  11500
--   NULL (total) 5 nota 95000
-- ---------------------------------------------------------------------
SELECT DATE(p.tgl_penjualan) AS tanggal,
       COUNT(DISTINCT p.id_penjualan) AS nota,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
WHERE p.tgl_penjualan >= '2026-09-01' AND p.tgl_penjualan < '2026-09-08'
GROUP BY DATE(p.tgl_penjualan) WITH ROLLUP;

-- ---------------------------------------------------------------------
-- Langkah 5: KI-01 omzet per bulan, dengan ROLLUP
-- Titik Analisis 2: bandingkan COUNT(*) dengan COUNT(DISTINCT).
-- Hasil diharapkan (bulan | COUNT(*) | COUNT(DISTINCT) | omzet):
--   2026-09 | 36 | 18 | 470500
--   2026-10 | 24 | 12 | 243500
--   NULL    | 60 | 30 | 714000
-- ---------------------------------------------------------------------
SELECT DATE_FORMAT(p.tgl_penjualan, '%Y-%m') AS bulan,
       COUNT(*) AS pakai_count_star,
       COUNT(DISTINCT p.id_penjualan) AS pakai_distinct,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
GROUP BY DATE_FORMAT(p.tgl_penjualan, '%Y-%m') WITH ROLLUP;

-- ---------------------------------------------------------------------
-- Langkah 6: HAVING
-- (a) kasir yang melayani lebih dari 20 nota
--     Hasil diharapkan: Empty set (tiap kasir paling banyak 8 nota)
-- ---------------------------------------------------------------------
SELECT pt.kode_petugas, pt.nama_petugas, COUNT(*) AS nota
FROM penjualan p
JOIN petugas pt ON pt.id_petugas = p.id_petugas
GROUP BY pt.id_petugas, pt.kode_petugas, pt.nama_petugas
HAVING COUNT(*) > 20;

-- (a2) versi batas lebih kecil agar HAVING terlihat bekerja
--      Hasil diharapkan: 6 baris (K01, K02, K03 = 8 nota; K04, K05, K06 = 2 nota)
SELECT pt.kode_petugas, pt.nama_petugas, COUNT(*) AS nota
FROM penjualan p
JOIN petugas pt ON pt.id_petugas = p.id_petugas
GROUP BY pt.id_petugas, pt.kode_petugas, pt.nama_petugas
HAVING COUNT(*) >= 2;

-- (b) barang dengan total qty terjual kurang dari 10
--     Hasil diharapkan: 19 baris (dari 24 barang yang pernah terjual)
SELECT b.kode_barang, b.nama_barang, SUM(d.qty_detail_penjualan) AS total_qty
FROM barang b
JOIN detail_penjualan d ON d.id_barang = b.id_barang
GROUP BY b.id_barang, b.kode_barang, b.nama_barang
HAVING SUM(d.qty_detail_penjualan) < 10;

-- ---------------------------------------------------------------------
-- Titik Analisis 3: rata-rata belanja per nota untuk anggota saja
-- Syarat "anggota saja" ada di WHERE (menyaring baris sebelum dikelompokkan).
-- COUNT(DISTINCT) dipakai agar yang dihitung nota, bukan baris detail.
-- Hasil diharapkan: 24937.5 (24 nota anggota)
-- ---------------------------------------------------------------------
SELECT SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan)
       / COUNT(DISTINCT p.id_penjualan) AS rata_rata_belanja
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
WHERE p.id_anggota IS NOT NULL;

-- Pembanding tanpa syarat anggota. Hasil diharapkan: 23800 (30 nota)
SELECT SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan)
       / COUNT(DISTINCT p.id_penjualan) AS rata_rata_semua
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan;

-- ---------------------------------------------------------------------
-- Latihan E.1: total nota dengan diskon 5% untuk anggota aktif (AB-02),
-- dibandingkan dengan bayar_penjualan; tampilkan kembalian > 4000.
-- Hasil diharapkan: 12 baris, mis. PJ-2609-0001 kembalian 10025,
-- PJ-2609-0002 kembalian 4100, PJ-2610-0012 kembalian 4400.
-- ---------------------------------------------------------------------
SELECT p.no_nota_penjualan,
       a.status_anggota,
       p.bayar_penjualan,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS total,
       CASE WHEN a.status_anggota = 'aktif'
            THEN SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) * 0.95
            ELSE SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan)
       END AS total_diskon,
       p.bayar_penjualan -
       CASE WHEN a.status_anggota = 'aktif'
            THEN SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) * 0.95
            ELSE SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan)
       END AS kembalian
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
LEFT JOIN anggota a ON a.id_anggota = p.id_anggota
GROUP BY p.id_penjualan, p.no_nota_penjualan, a.status_anggota, p.bayar_penjualan
HAVING kembalian > 4000;

-- ---------------------------------------------------------------------
-- Latihan E.2: omzet per bulan per kategori barang dengan ROLLUP
-- Hasil diharapkan: 9 baris
--   2026-09 ATK 209500 | makanan 186000 | minuman 75000 | NULL 470500
--   2026-10 ATK  94000 | makanan  89500 | minuman 60000 | NULL 243500
--   NULL    NULL 714000
-- NULL pada kategori_barang = subtotal satu bulan;
-- NULL pada bulan dan kategori = total keseluruhan.
-- ---------------------------------------------------------------------
SELECT DATE_FORMAT(p.tgl_penjualan, '%Y-%m') AS bulan,
       b.kategori_barang,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
JOIN barang b ON b.id_barang = d.id_barang
GROUP BY DATE_FORMAT(p.tgl_penjualan, '%Y-%m'), b.kategori_barang WITH ROLLUP;
