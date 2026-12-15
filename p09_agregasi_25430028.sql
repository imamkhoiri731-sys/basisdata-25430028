-- =====================================================================
-- p09_agregasi_25430028.sql | Milestone Proyek 9: Laporan Ringkasan Klinik
-- NIM 25430028 | Basis data proyek: klinik_028 (Klinik IK Sehat)
-- Prasyarat : p05_ddl_klinik_25430028.sql dan p06_data_25430028.sql
--             sudah dijalankan (20 kunjungan, 20 pembayaran).
-- Isi       : 5 laporan ringkasan; Laporan 1 memakai WITH ROLLUP,
--             Laporan 2 memakai HAVING. Semua dijalankan dengan
--             ONLY_FULL_GROUP_BY aktif.
-- Catatan   : data klinik hanya mencakup satu bulan (Oktober 2026),
--             sehingga pengelompokan dipilih per poli, dokter, jenis
--             tindakan, obat, dan status/metode bayar (masing-masing
--             minimal 3 kelompok).
-- =====================================================================

USE klinik_028;

-- Mode ketat berlaku untuk sesi ini saja; ulangi setelah
-- "No connection. Trying to reconnect..."
SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');
SELECT @@sql_mode;

-- ---------------------------------------------------------------------
-- LAPORAN 1 | KI-01: jumlah kunjungan per poli | WITH ROLLUP
-- Dikelompokkan per : poli (nama_poli)
-- Alasan GROUP BY satu kolom:
-- Saya menggunakan GROUP BY nama_poli WITH ROLLUP agar hasilnya
-- menampilkan jumlah kunjungan setiap poli dan satu baris total keseluruhan.
-- Jika menggunakan tiga kolom (id_poli, kode_poli, nama_poli),
-- ROLLUP akan menghasilkan beberapa baris subtotal dengan nilai NULL,
-- bukan hanya satu baris total akhir. Hal ini sama seperti Latihan E.2,
-- yaitu NULL pada hasil ROLLUP menandakan subtotal atau total keseluruhan.
-- Hasil diharapkan  : 6 baris
-- Gigi 3 | Gizi 1 | Kesehatan Ibu dan Anak 5 | Lansia 2 | Umum 9 | NULL 20
-- ---------------------------------------------------------------------

SELECT l.nama_poli, COUNT(*) AS jumlah
FROM kunjungan k
JOIN poli l ON l.id_poli = k.id_poli
GROUP BY l.nama_poli WITH ROLLUP;


-- ---------------------------------------------------------------------
-- LAPORAN 2 | KI-01 (turunan): beban kunjungan per dokter | HAVING
-- Dikelompokkan per : dokter (id_dokter, nama_dokter)
-- Syarat HAVING     : dokter dengan minimal 3 kunjungan
-- Hasil diharapkan  : 4 baris
-- dr. Ayu Lestari 6 | dr. Hendra Wijaya 6
-- drg. Rudi Hartono 3 | dr. Fajar Nugroho, Sp.A 3
-- (dr. Maya Puspita, Sp.OG hanya 2 kunjungan, sehingga tersaring HAVING)
-- ---------------------------------------------------------------------

SELECT d.nama_dokter, COUNT(*) AS jumlah
FROM kunjungan k
JOIN dokter d ON d.id_dokter = k.id_dokter
GROUP BY d.id_dokter, d.nama_dokter
HAVING COUNT(*) >= 3;


-- ---------------------------------------------------------------------
-- LAPORAN 3 | KI-04: pendapatan tindakan per jenis tindakan
-- Dikelompokkan per : jenis tindakan (id_tindakan, nama_tindakan)
-- Dihitung          : jumlah tindakan dan SUM(tarif_saat_tindakan)
-- Hasil diharapkan  : 7 baris, jumlah tindakan 32, total Rp1.225.000
-- ---------------------------------------------------------------------

SELECT t.nama_tindakan,
       COUNT(*) AS jumlah_tindakan,
       SUM(dt.tarif_saat_tindakan) AS total_pendapatan
FROM detail_tindakan dt
JOIN tindakan t ON t.id_tindakan = dt.id_tindakan
GROUP BY t.id_tindakan, t.nama_tindakan;


-- ---------------------------------------------------------------------
-- LAPORAN 4 | KI-04: pendapatan obat per obat
-- Dikelompokkan per : obat (id_obat, nama_obat)
-- Dihitung          : jumlah resep, total qty, dan total pendapatan
-- Hasil diharapkan  : 7 baris, jumlah resep 30, total Rp435.400
-- Catatan           : tindakan dan obat dihitung di laporan terpisah agar
--                     nilai tidak berlipat akibat JOIN dua tabel detail.
-- ---------------------------------------------------------------------

SELECT o.nama_obat,
       COUNT(*) AS jumlah_resep,
       SUM(dr.qty_obat_resep) AS total_qty,
       SUM(dr.qty_obat_resep * dr.harga_satuan_resep) AS total_pendapatan
FROM detail_resep dr
JOIN obat o ON o.id_obat = dr.id_obat
GROUP BY o.id_obat, o.nama_obat;


-- ---------------------------------------------------------------------
-- LAPORAN 5 | KI-05 (ringkasan): pembayaran per status dan metode bayar
-- Dikelompokkan per : status_bayar dan metode_bayar
-- Dihitung          : jumlah pembayaran dan SUM(jumlah_bayar)
-- Hasil diharapkan  : 3 baris, total 20 pembayaran
-- belum_lunas / tunai 3 / 0
-- lunas / tunai 9 / 720000
-- lunas / transfer 8 / 464400
-- Catatan           : total_bayar kelompok belum_lunas = 0 karena belum
--                     ada uang yang masuk.
-- ---------------------------------------------------------------------

SELECT status_bayar, metode_bayar,
       COUNT(*) AS jumlah_pembayaran,
       SUM(jumlah_bayar) AS total_bayar
FROM pembayaran
GROUP BY status_bayar, metode_bayar;
