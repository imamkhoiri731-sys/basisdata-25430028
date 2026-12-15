
-- =====================================================
-- MODUL 10: JOIN
-- Database: kopma_dumy
-- NIM: 25430028
-- =====================================================

USE kopma_dumy;

-- -----------------------------------------------------
-- 1. KI-01: Omzet dan jumlah nota per bulan
-- Jalur ERD: penjualan -> detail_penjualan
-- -----------------------------------------------------

SELECT
    YEAR(p.tgl_penjualan) AS tahun,
    MONTH(p.tgl_penjualan) AS bulan,
    COUNT(DISTINCT p.id_penjualan) AS jumlah_nota,
    SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS total_omzet
FROM penjualan p
JOIN detail_penjualan d
    ON d.id_penjualan = p.id_penjualan
GROUP BY
    YEAR(p.tgl_penjualan),
    MONTH(p.tgl_penjualan)
ORDER BY tahun, bulan;


-- -----------------------------------------------------
-- 2. KI-02: Lima barang terlaris setiap bulan
-- Jalur ERD: penjualan -> detail_penjualan -> barang
-- -----------------------------------------------------

SELECT
    tahun,
    bulan,
    kode_barang,
    nama_barang,
    jumlah_terjual
FROM (
    SELECT
        YEAR(p.tgl_penjualan) AS tahun,
        MONTH(p.tgl_penjualan) AS bulan,
        b.kode_barang,
        b.nama_barang,
        SUM(d.qty_detail_penjualan) AS jumlah_terjual,
        ROW_NUMBER() OVER (
            PARTITION BY YEAR(p.tgl_penjualan), MONTH(p.tgl_penjualan)
            ORDER BY SUM(d.qty_detail_penjualan) DESC
        ) AS peringkat
    FROM penjualan p
    JOIN detail_penjualan d
        ON d.id_penjualan = p.id_penjualan
    JOIN barang b
        ON b.id_barang = d.id_barang
    GROUP BY
        YEAR(p.tgl_penjualan),
        MONTH(p.tgl_penjualan),
        b.id_barang,
        b.kode_barang,
        b.nama_barang
) AS ranking_barang
WHERE peringkat <= 5
ORDER BY tahun, bulan, peringkat;

-- -----------------------------------------------------
-- 3. KI-04: Sepuluh anggota dengan belanja terbesar
-- Jalur ERD: anggota -> penjualan -> detail_penjualan
-- -----------------------------------------------------

SELECT
    a.no_anggota,
    a.nama_anggota,
    COUNT(DISTINCT p.id_penjualan) AS jumlah_nota,
    SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS total_belanja
FROM anggota a
JOIN penjualan p
    ON p.id_anggota = a.id_anggota
JOIN detail_penjualan d
    ON d.id_penjualan = p.id_penjualan
GROUP BY
    a.id_anggota,
    a.no_anggota,
    a.nama_anggota
ORDER BY total_belanja DESC
LIMIT 10;


-- -----------------------------------------------------
-- 4. Barang yang belum pernah terjual
-- Jalur ERD: barang -> detail_penjualan
-- Menggunakan LEFT JOIN untuk mencari data tanpa pasangan
-- -----------------------------------------------------

SELECT
    b.kode_barang,
    b.nama_barang
FROM barang b
LEFT JOIN detail_penjualan d
    ON d.id_barang = b.id_barang
WHERE d.id_barang IS NULL
ORDER BY b.kode_barang;


-- -----------------------------------------------------
-- 5. Omzet dan jumlah nota setiap petugas
-- Jalur ERD: petugas -> penjualan -> detail_penjualan
-- Menggunakan JOIN dengan agregasi
-- -----------------------------------------------------

SELECT
    pt.kode_petugas,
    pt.nama_petugas,
    COUNT(DISTINCT p.id_penjualan) AS jumlah_nota,
    COALESCE(
        SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan),
        0
    ) AS total_omzet
FROM petugas pt
LEFT JOIN penjualan p
    ON p.id_petugas = pt.id_petugas
LEFT JOIN detail_penjualan d
    ON d.id_penjualan = p.id_penjualan
GROUP BY
    pt.id_petugas,
    pt.kode_petugas,
    pt.nama_petugas
ORDER BY total_omzet DESC;
