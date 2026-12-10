/* ============================================================
   03 - ÖRNEK VERİ
   Tanım tablolarında en az 10, işlem tablolarında en az 30 kayıt.
   Sınavlar sp_SinavOlustur ile eklenir, yani K8 trigger'ı gerçekten çalışır.
   Numaralar (1, 2, 3...) boş veritabanına göredir: önce 01 ve 02 çalışmalı.
   ============================================================ */
USE SinavGozetmenDB;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO
IF EXISTS (SELECT 1 FROM dbo.Sinav)
BEGIN
    RAISERROR(N'Örnek veri zaten yüklü. Baştan kurmak için önce 01 ve 02 dosyalarını çalıştırın.', 16, 1);
    SET NOEXEC ON;   -- dosyanın kalanını atla
END
GO

INSERT INTO dbo.Ayarlar (AyarAdi, Deger, Aciklama) VALUES
(N'MinGorevArasiDk', 30, N'K7: Aynı gündeki iki görev arasındaki en az süre (dakika)'),
(N'MaxDonemGorevDk', 1200, N'K9: Dönemlik en fazla görev süresi (dakika, 20 saat)'),
(N'GozetmenBasinaOgrenci', 40, N'Eksik gözetmen raporu: kaç öğrenciye bir gözetmen'),
(N'MinGozetmen', 2, N'Eksik gözetmen raporu: sınav başına en az gözetmen');

INSERT INTO dbo.AkademikDonem (AkademikYil, Donem, BaslangicTarihi, BitisTarihi) VALUES
(N'2022-2023', N'Güz', '2022-09-19', '2023-02-05'),
(N'2022-2023', N'Bahar', '2023-02-15', '2023-06-30'),
(N'2023-2024', N'Güz', '2023-09-19', '2024-02-05'),
(N'2023-2024', N'Bahar', '2024-02-15', '2024-06-30'),
(N'2024-2025', N'Güz', '2024-09-19', '2025-02-05'),
(N'2024-2025', N'Bahar', '2025-02-15', '2025-06-30'),
(N'2025-2026', N'Güz', '2025-09-19', '2026-02-05'),
(N'2025-2026', N'Bahar', '2026-02-15', '2026-06-30'),
(N'2026-2027', N'Güz', '2026-09-19', '2027-02-05'),
(N'2026-2027', N'Bahar', '2027-02-15', '2027-06-30');

INSERT INTO dbo.Bolum (BolumAdi) VALUES
(N'Bilgisayar Mühendisliği'),
(N'Elektrik-Elektronik Mühendisliği'),
(N'Makine Mühendisliği'),
(N'İnşaat Mühendisliği'),
(N'Endüstri Mühendisliği'),
(N'Kimya Mühendisliği'),
(N'Çevre Mühendisliği'),
(N'Gıda Mühendisliği'),
(N'Metalurji ve Malzeme Mühendisliği'),
(N'Matematik');

INSERT INTO dbo.Gozetmen (PersonelNo, Unvan, AdSoyad, BolumId) VALUES
(N'P1001', N'Prof. Dr.', N'Ahmet Yıldız', 1),
(N'P1002', N'Doç. Dr.', N'Elif Kara', 1),
(N'P1003', N'Dr. Öğr. Üyesi', N'Murat Çelik', 1),
(N'P1004', N'Arş. Gör.', N'Zeynep Aydın', 1),
(N'P1005', N'Arş. Gör.', N'Can Öztürk', 1),
(N'P1006', N'Prof. Dr.', N'Hülya Şahin', 2),
(N'P1007', N'Doç. Dr.', N'Kemal Arslan', 2),
(N'P1008', N'Arş. Gör.', N'Selin Koç', 2),
(N'P1009', N'Dr. Öğr. Üyesi', N'Burak Güneş', 3),
(N'P1010', N'Arş. Gör.', N'Derya Polat', 3),
(N'P1011', N'Doç. Dr.', N'İsmail Tekin', 4),
(N'P1012', N'Arş. Gör.', N'Gizem Ünal', 4),
(N'P1013', N'Dr. Öğr. Üyesi', N'Oğuz Erdem', 5),
(N'P1014', N'Arş. Gör.', N'Pınar Doğan', 5),
(N'P1015', N'Öğr. Gör.', N'Sinan Işık', 10);

INSERT INTO dbo.Ders (DersKodu, DersAdi, BolumId, Sinif, Sube, SorumluGozetmenId) VALUES
(N'BMS203', N'Veri Yapıları ve Algoritmalar', 1, 2, N'A', 1),
(N'BMS301', N'Kabuk Programlama', 1, 3, N'A', 2),
(N'BMS303', N'Veritabanı Yönetim Sistemleri', 1, 3, N'A', 3),
(N'BMS305', N'İşletim Sistemleri', 1, 3, N'A', 1),
(N'BMS101', N'Programlamaya Giriş', 1, 1, N'A', 2),
(N'EEM201', N'Devre Teorisi', 2, 2, N'A', 6),
(N'EEM305', N'Kontrol Sistemleri', 2, 3, N'A', 7),
(N'EEM307', N'Haberleşme', 2, 3, N'A', 6),
(N'MAK201', N'Termodinamik', 3, 2, N'A', 9),
(N'MAK203', N'Malzeme Bilgisi', 3, 2, N'A', 9),
(N'INS201', N'Statik', 4, 2, N'A', 11),
(N'INS303', N'Yapı Analizi', 4, 3, N'A', 11),
(N'END301', N'Yöneylem Araştırması', 5, 3, N'A', 13),
(N'MAT101', N'Matematik I', 10, 1, N'A', 15),
(N'MAT101', N'Matematik I', 10, 1, N'B', 15);

INSERT INTO dbo.Salon (SalonAdi, Bina, Kat, Kapasite) VALUES
(N'D101', N'Mühendislik A Blok', 1, 60),
(N'D102', N'Mühendislik A Blok', 1, 60),
(N'D201', N'Mühendislik A Blok', 2, 45),
(N'D202', N'Mühendislik A Blok', 2, 45),
(N'Amfi 1', N'Mühendislik A Blok', 0, 120),
(N'Amfi 2', N'Mühendislik A Blok', 0, 150),
(N'B101', N'Mühendislik B Blok', 1, 50),
(N'B102', N'Mühendislik B Blok', 1, 50),
(N'B201', N'Mühendislik B Blok', 2, 40),
(N'B202', N'Mühendislik B Blok', 2, 40),
(N'Lab 1', N'Mühendislik B Blok', 0, 30),
(N'C101', N'Merkezi Derslik', 1, 80);

-- Kullanıcılar: koordinator / Koor123!   ve   p1001 ... p1015 / Goz123!
-- Hash, satırın kendi tuzuna bağlı olduğu için önce satır eklenir, sonra hash hesaplanır
INSERT INTO dbo.Kullanici (KullaniciAdi, SifreHash, Rol, GozetmenId)
VALUES (N'koordinator', 0x00, N'Koordinator', NULL);
INSERT INTO dbo.Kullanici (KullaniciAdi, SifreHash, Rol, GozetmenId)
SELECT LOWER(PersonelNo), 0x00, N'Gozetmen', GozetmenId FROM dbo.Gozetmen;
UPDATE dbo.Kullanici
SET SifreHash = HASHBYTES('SHA2_256', CONCAT(CASE WHEN Rol = N'Koordinator' THEN N'Koor123!' ELSE N'Goz123!' END, SifreTuz));

-- İzinler sınavlardan önce eklenir; böylece bazı sorumlular K8'de atanamaz ve uyarı oluşur
INSERT INTO dbo.GozetmenIzin (GozetmenId, Tarih) VALUES
(1, '2026-11-09'), (11, '2026-11-09'), (15, '2026-11-09'), (6, '2026-11-10'), (8, '2026-11-10'),
(6, '2026-11-11'), (13, '2026-11-11'), (12, '2026-11-12'), (2, '2026-11-13'), (11, '2026-11-13'),
(2, '2026-11-16'), (10, '2026-11-16'), (3, '2026-11-17'), (6, '2026-11-17'), (2, '2026-11-18'),
(9, '2026-11-18'), (14, '2027-01-04'), (2, '2027-01-05'), (4, '2027-01-06'), (11, '2027-01-06'),
(13, '2027-01-06'), (2, '2027-01-08'), (9, '2027-01-08'), (1, '2027-01-12'), (4, '2027-01-25'),
(1, '2027-01-26'), (3, '2027-01-26'), (4, '2027-01-28'), (11, '2027-01-29'), (13, '2027-01-29'),
(8, '2027-02-01'), (6, '2027-02-03');

GO
-- Sınavlar: dönem, ders, tür, tarih, başlangıç, süre, öğrenci
EXEC dbo.sp_SinavOlustur 9, 11, N'Vize', '2026-11-09', '11:00', 90, 82;
EXEC dbo.sp_SinavOlustur 9, 15, N'Vize', '2026-11-09', '13:30', 90, 115;
EXEC dbo.sp_SinavOlustur 9, 7, N'Vize', '2026-11-10', '09:00', 90, 64;
EXEC dbo.sp_SinavOlustur 9, 6, N'Vize', '2026-11-10', '13:30', 75, 85;
EXEC dbo.sp_SinavOlustur 9, 12, N'Vize', '2026-11-11', '09:00', 75, 45;
EXEC dbo.sp_SinavOlustur 9, 13, N'Vize', '2026-11-11', '13:30', 75, 50;
EXEC dbo.sp_SinavOlustur 9, 10, N'Vize', '2026-11-12', '09:00', 75, 70;
EXEC dbo.sp_SinavOlustur 9, 9, N'Vize', '2026-11-12', '13:30', 60, 76;
EXEC dbo.sp_SinavOlustur 9, 1, N'Vize', '2026-11-13', '09:00', 90, 95;
EXEC dbo.sp_SinavOlustur 9, 8, N'Vize', '2026-11-13', '13:30', 75, 58;
EXEC dbo.sp_SinavOlustur 9, 14, N'Vize', '2026-11-16', '09:00', 75, 120;
EXEC dbo.sp_SinavOlustur 9, 5, N'Vize', '2026-11-16', '13:30', 60, 110;
EXEC dbo.sp_SinavOlustur 9, 3, N'Vize', '2026-11-17', '11:00', 60, 88;
EXEC dbo.sp_SinavOlustur 9, 4, N'Vize', '2026-11-17', '13:30', 75, 72;
EXEC dbo.sp_SinavOlustur 9, 2, N'Vize', '2026-11-18', '11:00', 90, 60;
EXEC dbo.sp_SinavOlustur 9, 4, N'Final', '2027-01-04', '09:00', 120, 72;
EXEC dbo.sp_SinavOlustur 9, 14, N'Final', '2027-01-04', '15:30', 100, 120;
EXEC dbo.sp_SinavOlustur 9, 7, N'Final', '2027-01-05', '11:00', 120, 64;
EXEC dbo.sp_SinavOlustur 9, 6, N'Final', '2027-01-05', '13:30', 100, 85;
EXEC dbo.sp_SinavOlustur 9, 12, N'Final', '2027-01-06', '09:00', 90, 45;
EXEC dbo.sp_SinavOlustur 9, 13, N'Final', '2027-01-06', '15:30', 90, 50;
EXEC dbo.sp_SinavOlustur 9, 11, N'Final', '2027-01-07', '09:00', 90, 82;
EXEC dbo.sp_SinavOlustur 9, 1, N'Final', '2027-01-07', '13:30', 120, 95;
EXEC dbo.sp_SinavOlustur 9, 2, N'Final', '2027-01-08', '11:00', 90, 60;
EXEC dbo.sp_SinavOlustur 9, 10, N'Final', '2027-01-08', '15:30', 90, 70;
EXEC dbo.sp_SinavOlustur 9, 5, N'Final', '2027-01-11', '11:00', 90, 110;
EXEC dbo.sp_SinavOlustur 9, 9, N'Final', '2027-01-11', '13:30', 120, 76;
EXEC dbo.sp_SinavOlustur 9, 3, N'Final', '2027-01-12', '09:00', 100, 88;
EXEC dbo.sp_SinavOlustur 9, 8, N'Final', '2027-01-12', '13:30', 120, 58;
EXEC dbo.sp_SinavOlustur 9, 15, N'Final', '2027-01-13', '11:00', 100, 115;
EXEC dbo.sp_SinavOlustur 9, 7, N'Bütünleme', '2027-01-25', '11:00', 100, 21;
EXEC dbo.sp_SinavOlustur 9, 5, N'Bütünleme', '2027-01-25', '13:30', 90, 36;
EXEC dbo.sp_SinavOlustur 9, 1, N'Bütünleme', '2027-01-26', '09:00', 100, 31;
EXEC dbo.sp_SinavOlustur 9, 3, N'Bütünleme', '2027-01-26', '13:30', 90, 29;
EXEC dbo.sp_SinavOlustur 9, 11, N'Bütünleme', '2027-01-27', '09:00', 90, 27;
EXEC dbo.sp_SinavOlustur 9, 14, N'Bütünleme', '2027-01-27', '15:30', 100, 40;
EXEC dbo.sp_SinavOlustur 9, 2, N'Bütünleme', '2027-01-28', '09:00', 100, 20;
EXEC dbo.sp_SinavOlustur 9, 13, N'Bütünleme', '2027-01-28', '15:30', 90, 16;
EXEC dbo.sp_SinavOlustur 9, 12, N'Bütünleme', '2027-01-29', '11:00', 100, 15;
EXEC dbo.sp_SinavOlustur 9, 9, N'Bütünleme', '2027-01-29', '13:30', 100, 25;
EXEC dbo.sp_SinavOlustur 9, 6, N'Bütünleme', '2027-02-01', '11:00', 90, 28;
EXEC dbo.sp_SinavOlustur 9, 10, N'Bütünleme', '2027-02-01', '13:30', 90, 23;
EXEC dbo.sp_SinavOlustur 9, 4, N'Bütünleme', '2027-02-02', '11:00', 100, 24;
EXEC dbo.sp_SinavOlustur 9, 15, N'Bütünleme', '2027-02-02', '15:30', 100, 38;
EXEC dbo.sp_SinavOlustur 9, 8, N'Bütünleme', '2027-02-03', '09:00', 90, 19;

GO
-- Salon atamaları (SinavId, SalonId)
INSERT INTO dbo.SinavSalon (SinavId, SalonId) VALUES
(1, 5), (2, 5), (3, 12), (4, 12), (4, 11), (5, 3), (6, 7), (7, 12),
(8, 1), (8, 11), (9, 5), (10, 1), (11, 5), (12, 12), (12, 11), (13, 5),
(14, 12), (15, 1), (16, 1), (16, 11), (18, 12), (19, 5), (20, 3), (21, 7),
(22, 5), (23, 5), (24, 1), (25, 12), (26, 5), (27, 12), (28, 12), (28, 11),
(29, 1), (31, 11), (32, 9), (33, 9), (34, 11), (35, 11), (36, 9), (38, 11),
(39, 11), (40, 11), (41, 11), (42, 11), (43, 11), (44, 9), (45, 11);

-- Ek gözetmen atamaları (SinavId, GozetmenId); sorumlular K8 ile zaten atandı
INSERT INTO dbo.SinavGozetmen (SinavId, GozetmenId) VALUES
(1, 4), (1, 5), (1, 8), (2, 10), (2, 12), (2, 14), (3, 4), (4, 5),
(4, 10), (4, 12), (5, 8), (6, 14), (6, 3), (7, 13), (8, 5), (9, 8),
(9, 10), (10, 12), (11, 13), (11, 14), (12, 3), (12, 4), (12, 5), (13, 4),
(13, 12), (13, 13), (14, 14), (15, 3), (15, 8), (17, 10), (17, 11), (18, 5),
(19, 4), (19, 12), (20, 2), (20, 7), (21, 14), (21, 3), (22, 13), (22, 8),
(23, 10), (23, 11), (24, 6), (24, 13), (25, 4), (25, 7), (26, 12), (26, 5),
(27, 2), (28, 14), (28, 8), (29, 3), (30, 9), (30, 6), (31, 10), (32, 11),
(33, 15), (33, 13), (34, 2), (34, 4), (35, 7), (36, 12), (37, 5), (39, 1),
(39, 14), (40, 3), (41, 9), (42, 11), (44, 8), (45, 10), (45, 15);

GO
-- Kesinleştirme, gözetmen değişikliği (K11 log'u) ve iptal (K10 log'u)
EXEC dbo.sp_SinavKesinlestir 1;
EXEC dbo.sp_SinavKesinlestir 2;
EXEC dbo.sp_SinavKesinlestir 3;
EXEC dbo.sp_SinavKesinlestir 4;
EXEC dbo.sp_SinavKesinlestir 5;
EXEC dbo.sp_SinavKesinlestir 6;
EXEC dbo.sp_SinavKesinlestir 7;
EXEC dbo.sp_SinavKesinlestir 8;
EXEC dbo.sp_SinavKesinlestir 9;
EXEC dbo.sp_SinavKesinlestir 10;
EXEC dbo.sp_SinavKesinlestir 11;
EXEC dbo.sp_SinavKesinlestir 13;
EXEC dbo.sp_SinavKesinlestir 14;
EXEC dbo.sp_SinavKesinlestir 15;
EXEC dbo.sp_SinavKesinlestir 18;
EXEC dbo.sp_SinavKesinlestir 19;
EXEC dbo.sp_SinavKesinlestir 20;
EXEC dbo.sp_SinavKesinlestir 21;
EXEC dbo.sp_SinavKesinlestir 22;
EXEC dbo.sp_GozetmenDegistir 3, 4, 15;
EXEC dbo.sp_GozetmenDegistir 6, 3, 15;
EXEC dbo.sp_GozetmenDegistir 9, 10, 15;
EXEC dbo.sp_GozetmenDegistir 15, 8, 15;
EXEC dbo.sp_GozetmenDegistir 18, 5, 15;
EXEC dbo.sp_GozetmenDegistir 21, 3, 12;
EXEC dbo.sp_SinavIptal 12;
EXEC dbo.sp_SinavIptal 23;
EXEC dbo.sp_SinavIptal 24;
EXEC dbo.sp_SinavIptal 33;
EXEC dbo.sp_SinavIptal 40;
EXEC dbo.sp_SinavIptal 42;

GO
-- Kontrol: Kayit sütunu Beklenen ile aynı olmalı
SELECT N'Gozetmen' AS Tablo, COUNT(*) AS Kayit, 15 AS Beklenen FROM dbo.Gozetmen
UNION ALL SELECT N'Ders' AS Tablo, COUNT(*) AS Kayit, 15 AS Beklenen FROM dbo.Ders
UNION ALL SELECT N'Salon' AS Tablo, COUNT(*) AS Kayit, 12 AS Beklenen FROM dbo.Salon
UNION ALL SELECT N'AkademikDonem' AS Tablo, COUNT(*) AS Kayit, 10 AS Beklenen FROM dbo.AkademikDonem
UNION ALL SELECT N'Bolum' AS Tablo, COUNT(*) AS Kayit, 10 AS Beklenen FROM dbo.Bolum
UNION ALL SELECT N'Kullanici' AS Tablo, COUNT(*) AS Kayit, 16 AS Beklenen FROM dbo.Kullanici
UNION ALL SELECT N'Ayarlar' AS Tablo, COUNT(*) AS Kayit, 4 AS Beklenen FROM dbo.Ayarlar
UNION ALL SELECT N'GozetmenIzin' AS Tablo, COUNT(*) AS Kayit, 32 AS Beklenen FROM dbo.GozetmenIzin
UNION ALL SELECT N'Sinav' AS Tablo, COUNT(*) AS Kayit, 45 AS Beklenen FROM dbo.Sinav
UNION ALL SELECT N'SinavSalon' AS Tablo, COUNT(*) AS Kayit, 40 AS Beklenen FROM dbo.SinavSalon
UNION ALL SELECT N'SinavGozetmen' AS Tablo, COUNT(*) AS Kayit, 87 AS Beklenen FROM dbo.SinavGozetmen
UNION ALL SELECT N'IslemLog' AS Tablo, COUNT(*) AS Kayit, 33 AS Beklenen FROM dbo.IslemLog
UNION ALL SELECT N'Uyari' AS Tablo, COUNT(*) AS Kayit, 15 AS Beklenen FROM dbo.Uyari;
GO
SET NOEXEC OFF;
GO
