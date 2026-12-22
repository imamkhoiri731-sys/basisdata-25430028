-- =====================================================================
-- p11_subquery_25430028.sql | Milestone Proyek 11: Subquery dan Operasi Himpunan
-- NIM 25430028 | Basis data proyek: klinik_028 (Klinik IK Sehat)
-- Prasyarat : p05_ddl_klinik_25430028.sql dan p06_data_25430028.sql
--             sudah dijalankan (20 kunjungan, 30 baris detail_resep).
-- Isi       : 5 kueri analitis (1 subquery skalar, 1 NOT EXISTS, 1 tabel
--             turunan, 2 operasi himpunan), uji jebakan NOT IN, dan
--             perbandingan subquery dengan JOIN. Semua dijalankan dengan
--             ONLY_FULL_GROUP_BY aktif.
-- Catatan   : kode KI dicocokkan dengan p02_kebutuhan_data_25430028.md.
-- =====================================================================

USE klinik_028;

-- Mode ketat berlaku untuk sesi ini saja; ulangi setelah
-- "No connection. Trying to reconnect..."
SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');
SELECT @@sql_mode;   -- harus memuat ONLY_FULL_GROUP_BY

-- --------------------------------------------------------------------- NOT EXISTS dan LEFT JOIN sama-sama dapat mencari obat yang belum pernah diresepkan.
-- Dari hasil praktik, keduanya menghasilkan satu data yang sama, yaitu OB-008 Sirup batuk 60 ml.
-- Saya lebih memilih NOT EXISTS karena lebih mudah dipahami untuk kebutuhan ini.
-- K1 | KI-04 (pendukung): tindakan dengan tarif di atas rata-rata | SUBQUERY SKALAR
-- Hasil diharapkan : 3 baris (rata-rata tarif Rp71.428,57)
--   Pencabutan gigi 150000 | Penjahitan luka 120000 | Pemeriksaan kehamilan 75000
-- ---------------------------------------------------------------------
SELECT kode_tindakan, nama_tindakan, tarif_tindakan
FROM tindakan
WHERE tarif_tindakan > (
    SELECT AVG(tarif_tindakan)
    FROM tindakan
)
ORDER BY tarif_tindakan DESC;


-- ---------------------------------------------------------------------
-- K2 | KI-03: obat yang tidak pernah diresepkan | NOT EXISTS
-- Hasil diharapkan : 1 baris, OB-008 Sirup batuk 60 ml
-- ---------------------------------------------------------------------
SELECT o.kode_obat, o.nama_obat
FROM obat o
WHERE NOT EXISTS (
    SELECT 1
    FROM detail_resep dr
    WHERE dr.id_obat = o.id_obat
);


-- ---------------------------------------------------------------------
-- K3 | KI-04: rata-rata pendapatan tindakan per kunjungan | TABEL TURUNAN
-- Hasil diharapkan : 61250 (total Rp1.225.000 dibagi 20 kunjungan)
-- ---------------------------------------------------------------------
SELECT ROUND(AVG(t.total), 0) AS rata_tindakan_per_kunjungan
FROM (
    SELECT dt.id_kunjungan,
           SUM(dt.tarif_saat_tindakan) AS total
    FROM detail_tindakan dt
    GROUP BY dt.id_kunjungan
) AS t;


-- ---------------------------------------------------------------------
-- K4 | KI-03: obat yang diresepkan dan pernah dibeli dari pemasok | INTERSECT
-- Hasil diharapkan : 6 baris (id_obat 1, 2, 3, 5, 6, 7)
-- ---------------------------------------------------------------------
SELECT id_obat
FROM detail_resep
INTERSECT
SELECT id_obat
FROM detail_pembelian_obat;


-- ---------------------------------------------------------------------
-- K5 | KI-03: obat yang diresepkan tetapi belum pernah dibeli | EXCEPT
-- Hasil diharapkan : 1 baris (id_obat 4, Cetirizine 10 mg; stok 18 < batas minimum 40)
-- Catatan : urutan sisi menentukan hasil (A EXCEPT B tidak sama dengan B EXCEPT A).
-- ---------------------------------------------------------------------
SELECT id_obat
FROM detail_resep
EXCEPT
SELECT id_obat
FROM detail_pembelian_obat;


-- ---------------------------------------------------------------------
-- UJI JEBAKAN NOT IN pada data klinik
-- (a) NOT IN pada data asli. Hasil diharapkan : 1 baris (OB-008), sama dengan K2,
--     karena detail_resep.id_obat berstatus NOT NULL (periksa dengan DESCRIBE detail_resep).
-- ---------------------------------------------------------------------
DESCRIBE detail_resep;

SELECT o.kode_obat, o.nama_obat
FROM obat o
WHERE o.id_obat NOT IN (
    SELECT dr.id_obat
    FROM detail_resep dr
);


-- (b) Kasus uji dengan NULL memakai tabel SEMENTARA (data asli tidak diubah).
--     Hasil diharapkan : NOT IN = Empty set (salah); NOT EXISTS = 1 baris, OB-008 (benar).
CREATE TEMPORARY TABLE uji_not_in (
    id_obat INT
);

INSERT INTO uji_not_in (id_obat)
SELECT id_obat
FROM detail_resep;

INSERT INTO uji_not_in (id_obat)
VALUES (NULL);

-- NOT IN: Empty set karena subquery mengandung NULL.
SELECT o.kode_obat, o.nama_obat
FROM obat o
WHERE o.id_obat NOT IN (
    SELECT id_obat
    FROM uji_not_in
);

-- NOT EXISTS: OB-008 tetap ditemukan.
SELECT o.kode_obat, o.nama_obat
FROM obat o
WHERE NOT EXISTS (
    SELECT 1
    FROM uji_not_in u
    WHERE u.id_obat = o.id_obat
);

DROP TEMPORARY TABLE uji_not_in;


-- Penjelasan: mengapa proyek klinik aman dari jebakan, dan apa pelajaran dari kasus uji
-- (tulis 2-3 baris komentar dengan bahasa sendiri, tiap baris diawali tanda hubung dua):
-- Pada data asli, NOT IN aman karena detail_resep.id_obat tidak boleh NULL.
-- Namun, saat NULL ditambahkan pada tabel uji, NOT IN tidak menghasilkan data.
-- Saya belajar bahwa NOT EXISTS lebih aman digunakan untuk menghindari masalah NULL.


-- ---------------------------------------------------------------------
-- PERBANDINGAN SUBQUERY DAN JOIN (kebutuhan K2: obat yang tidak pernah diresepkan)
-- Versi subquery (NOT EXISTS) = K2 di atas. Versi JOIN = LEFT JOIN ... IS NULL.
-- Hasil diharapkan : sama, 1 baris (OB-008)
-- ---------------------------------------------------------------------
SELECT o.kode_obat, o.nama_obat
FROM obat o
LEFT JOIN detail_resep dr
    ON dr.id_obat = o.id_obat
WHERE dr.id_obat IS NULL;


-- Penjelasan perbandingan (2-3 baris komentar bahasa sendiri, tiap baris diawali tanda hubung dua):
-- NOT EXISTS dan LEFT JOIN sama-sama dapat mencari obat yang belum pernah diresepkan.
-- Dari hasil praktik, keduanya menghasilkan satu data yang sama, yaitu OB-008 Sirup batuk 60 ml.
-- Saya lebih memilih NOT EXISTS karena lebih mudah dipahami untuk kebutuhan ini.
