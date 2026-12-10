/* ============================================================
   02 - FONKSİYONLAR, VIEW, TRIGGER'LAR, STORED PROCEDURE'LER

   Ana fikir: "Uygun gözetmen" listesi ile kayıt anındaki trigger AYNI
   fonksiyonları çağırır. Kural tek yerde yazılır, iki yerde kullanılır.

   Hata numaraları: 50006 = K6, 50007 = K7, 50009 = K9, 50010 = K10,
                    50000 = diğer işlem hataları
   ============================================================ */
USE SinavGozetmenDB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ==================== FONKSİYONLAR ==================== */

-- Ayarlar tablosundan bir sayıyı okur
CREATE OR ALTER FUNCTION dbo.fn_Ayar (@AyarAdi nvarchar(50))
RETURNS int
AS
BEGIN
    RETURN (SELECT Deger FROM dbo.Ayarlar WHERE AyarAdi = @AyarAdi);
END
GO

-- K6: Gözetmen o gün izinli mi? (1 = izinli)
CREATE OR ALTER FUNCTION dbo.fn_IzinliMi (@GozetmenId int, @Tarih date)
RETURNS bit
AS
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.GozetmenIzin WHERE GozetmenId = @GozetmenId AND Tarih = @Tarih)
        RETURN 1;
    RETURN 0;
END
GO

-- K7: Gözetmenin aynı gündeki başka bir göreviyle bu sınav arasında yeterli ara yok mu? (1 = ihlal)
-- Ara = önce bitenin bitişi ile sonra başlayanın başlangıcı arasındaki dakika.
-- Sınavlar çakışıyorsa fark negatif çıkar, o da 30'dan küçük olduğu için ihlal sayılır.
CREATE OR ALTER FUNCTION dbo.fn_AraYetersizMi (@GozetmenId int, @SinavId int)
RETURNS bit
AS
BEGIN
    DECLARE @MinAra int = dbo.fn_Ayar(N'MinGorevArasiDk');

    IF EXISTS
    (
        SELECT 1
        FROM dbo.Sinav AS yeni
        JOIN dbo.Sinav AS diger ON diger.Tarih = yeni.Tarih AND diger.SinavId <> yeni.SinavId
        JOIN dbo.SinavGozetmen AS sg ON sg.SinavId = diger.SinavId
        WHERE yeni.SinavId = @SinavId
          AND sg.GozetmenId = @GozetmenId
          AND DATEDIFF(MINUTE, diger.BitisSaati, yeni.BaslangicSaati) < @MinAra
          AND DATEDIFF(MINUTE, yeni.BitisSaati, diger.BaslangicSaati) < @MinAra
    )
        RETURN 1;
    RETURN 0;
END
GO

-- K9: Gözetmenin bir dönemdeki toplam görev süresi (dakika)
CREATE OR ALTER FUNCTION dbo.fn_DonemGorevDakika (@GozetmenId int, @DonemId int)
RETURNS int
AS
BEGIN
    RETURN
    (
        SELECT ISNULL(SUM(s.SureDakika), 0)
        FROM dbo.SinavGozetmen AS sg
        JOIN dbo.Sinav AS s ON s.SinavId = sg.SinavId
        WHERE sg.GozetmenId = @GozetmenId AND s.DonemId = @DonemId
    );
END
GO

-- Ekran 5: Seçilen sınava atanabilecek gözetmenler (K6 + K7 + K9 + aktiflik)
CREATE OR ALTER FUNCTION dbo.fn_UygunGozetmenler (@SinavId int)
RETURNS TABLE
AS
RETURN
(
    SELECT g.GozetmenId, g.PersonelNo, g.Unvan, g.AdSoyad, b.BolumAdi,
           dbo.fn_DonemGorevDakika(g.GozetmenId, s.DonemId) AS DonemDakika
    FROM dbo.Sinav AS s
    CROSS JOIN dbo.Gozetmen AS g
    JOIN dbo.Bolum AS b ON b.BolumId = g.BolumId
    WHERE s.SinavId = @SinavId
      AND s.Durum <> N'İptal'
      AND g.Aktif = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.SinavGozetmen AS sg
                      WHERE sg.SinavId = s.SinavId AND sg.GozetmenId = g.GozetmenId)
      AND dbo.fn_IzinliMi(g.GozetmenId, s.Tarih) = 0
      AND dbo.fn_AraYetersizMi(g.GozetmenId, s.SinavId) = 0
      AND dbo.fn_DonemGorevDakika(g.GozetmenId, s.DonemId) + s.SureDakika <= dbo.fn_Ayar(N'MaxDonemGorevDk')
);
GO

-- Ekran 4: Seçilen sınavın saatinde boş olan aktif salonlar
-- Çakışma formülü ödevdeki gibi: Başlangıç1 < Bitiş2 VE Başlangıç2 < Bitiş1
CREATE OR ALTER FUNCTION dbo.fn_UygunSalonlar (@SinavId int)
RETURNS TABLE
AS
RETURN
(
    SELECT sl.SalonId, sl.SalonAdi, sl.Bina, sl.Kat, sl.Kapasite
    FROM dbo.Sinav AS s
    CROSS JOIN dbo.Salon AS sl
    WHERE s.SinavId = @SinavId
      AND s.Durum <> N'İptal'
      AND sl.Aktif = 1
      AND NOT EXISTS
      (
          SELECT 1
          FROM dbo.SinavSalon AS ss
          JOIN dbo.Sinav AS diger ON diger.SinavId = ss.SinavId
          WHERE ss.SalonId = sl.SalonId
            AND diger.Tarih = s.Tarih
            AND s.BaslangicSaati < diger.BitisSaati
            AND diger.BaslangicSaati < s.BitisSaati
      )
);
GO

/* ==================== VIEW ==================== */

-- Bir sınavın bütün bilgileri tek satırda. Sınav Yönetimi, Görevlerim ve raporlar bunu okur.
-- Salonlar virgülle birleştirilir (bir sınavın birden çok salonu olabilir).
CREATE OR ALTER VIEW dbo.vw_SinavDetay
AS
SELECT s.SinavId, s.DonemId, CONCAT(ad.AkademikYil, N' ', ad.Donem) AS DonemAdi,
       s.DersId, d.DersKodu, d.DersAdi, d.Sube,
       s.SinavTuru, s.Tarih, s.BaslangicSaati, s.BitisSaati, s.SureDakika,
       s.OgrenciSayisi, s.Durum,
       sl.Salonlar, ISNULL(sl.ToplamKapasite, 0) AS ToplamKapasite,
       gz.Gozetmenler, gz.GozetmenSayisi, gerek.GerekliGozetmen,
       -- Rapor (d) için bizim "eksik" tanımımız:
       CASE WHEN ISNULL(sl.ToplamKapasite, 0) < s.OgrenciSayisi THEN 1 ELSE 0 END AS SalonEksik,
       CASE WHEN gz.GozetmenSayisi < gerek.GerekliGozetmen     THEN 1 ELSE 0 END AS GozetmenEksik
FROM dbo.Sinav AS s
JOIN dbo.AkademikDonem AS ad ON ad.DonemId = s.DonemId
JOIN dbo.Ders AS d ON d.DersId = s.DersId
OUTER APPLY
(
    SELECT STRING_AGG(CONCAT(l.Bina, N' ', l.SalonAdi), N', ') AS Salonlar,
           SUM(l.Kapasite) AS ToplamKapasite
    FROM dbo.SinavSalon AS ss
    JOIN dbo.Salon AS l ON l.SalonId = ss.SalonId
    WHERE ss.SinavId = s.SinavId
) AS sl
OUTER APPLY
(
    SELECT STRING_AGG(CONCAT(g.Unvan, N' ', g.AdSoyad), N', ') AS Gozetmenler,
           COUNT(*) AS GozetmenSayisi
    FROM dbo.SinavGozetmen AS sg
    JOIN dbo.Gozetmen AS g ON g.GozetmenId = sg.GozetmenId
    WHERE sg.SinavId = s.SinavId
) AS gz
CROSS APPLY
(
    -- Öğrenci sayısı / 40 yukarı yuvarlanır, en az 2
    SELECT CASE WHEN CEILING(1.0 * s.OgrenciSayisi / dbo.fn_Ayar(N'GozetmenBasinaOgrenci')) < dbo.fn_Ayar(N'MinGozetmen')
                THEN dbo.fn_Ayar(N'MinGozetmen')
                ELSE CAST(CEILING(1.0 * s.OgrenciSayisi / dbo.fn_Ayar(N'GozetmenBasinaOgrenci')) AS int)
           END AS GerekliGozetmen
) AS gerek;
GO

/* ==================== TRIGGER'LAR ====================
   Trigger içinde THROW, işlemi geri alır ve mesajı uygulamaya iletir.
   inserted = yeni satırlar, deleted = eski satırlar. */

-- TRG 1 (K6, K7, K9): Atama eklenirken VEYA değiştirilirken kuralları denetler.
-- Trigger olduğu için SSMS'ten elle yapılan INSERT/UPDATE de yakalanır.
CREATE OR ALTER TRIGGER dbo.trg_SinavGozetmen_Kontrol
ON dbo.SinavGozetmen
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Mesaj nvarchar(300);

    -- Genel: iptal edilmiş sınava veya pasif gözetmene atama yapılamaz
    IF EXISTS (SELECT 1 FROM inserted AS i JOIN dbo.Sinav AS s ON s.SinavId = i.SinavId WHERE s.Durum = N'İptal')
        THROW 50010, N'İptal edilmiş sınava gözetmen atanamaz.', 1;

    IF EXISTS (SELECT 1 FROM inserted AS i JOIN dbo.Gozetmen AS g ON g.GozetmenId = i.GozetmenId WHERE g.Aktif = 0)
        THROW 50000, N'Pasif durumdaki gözetmen göreve atanamaz.', 1;

    -- K6: izin günü
    SELECT TOP (1) @Mesaj = CONCAT(N'K6: ', g.AdSoyad, N' ', CONVERT(nvarchar(10), s.Tarih, 104),
                                   N' tarihinde izinli, göreve atanamaz.')
    FROM inserted AS i
    JOIN dbo.Sinav AS s    ON s.SinavId = i.SinavId
    JOIN dbo.Gozetmen AS g ON g.GozetmenId = i.GozetmenId
    WHERE dbo.fn_IzinliMi(i.GozetmenId, s.Tarih) = 1;

    IF @Mesaj IS NOT NULL
        THROW 50006, @Mesaj, 1;

    -- K7: iki görev arasında en az 30 dakika
    SELECT TOP (1) @Mesaj = CONCAT(N'K7: ', g.AdSoyad, N' için aynı gündeki iki görev arasında en az ',
                                   dbo.fn_Ayar(N'MinGorevArasiDk'), N' dakika ara olmalıdır.')
    FROM inserted AS i
    JOIN dbo.Gozetmen AS g ON g.GozetmenId = i.GozetmenId
    WHERE dbo.fn_AraYetersizMi(i.GozetmenId, i.SinavId) = 1;

    IF @Mesaj IS NOT NULL
        THROW 50007, @Mesaj, 1;

    -- K9: dönem toplamı (AFTER trigger olduğu için yeni atama toplama zaten dahildir)
    SELECT TOP (1) @Mesaj = CONCAT(N'K9: ', g.AdSoyad, N' bu atamayla dönemde ',
                                   dbo.fn_DonemGorevDakika(i.GozetmenId, s.DonemId), N' dakikaya ulaşıyor. Sınır ',
                                   dbo.fn_Ayar(N'MaxDonemGorevDk'), N' dakikadır.')
    FROM inserted AS i
    JOIN dbo.Sinav AS s    ON s.SinavId = i.SinavId
    JOIN dbo.Gozetmen AS g ON g.GozetmenId = i.GozetmenId
    WHERE dbo.fn_DonemGorevDakika(i.GozetmenId, s.DonemId) > dbo.fn_Ayar(N'MaxDonemGorevDk');

    IF @Mesaj IS NOT NULL
        THROW 50009, @Mesaj, 1;
END
GO

-- TRG 2 (K8): Sınav oluşturulunca dersin sorumlusu otomatik gözetmen atanır.
-- Sorumlu K6/K7/K9'a takılıyorsa sınav yine oluşur, atama atlanır ve uyarı yazılır.
-- Aynı anda birden çok sınav eklenirse hepsi sırayla işlensin diye döngü var.
CREATE OR ALTER TRIGGER dbo.trg_Sinav_SorumluAta
ON dbo.Sinav
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @SinavId int, @SorumluId int;

    SELECT @SinavId = MIN(SinavId) FROM inserted;

    WHILE @SinavId IS NOT NULL
    BEGIN
        SELECT @SorumluId = d.SorumluGozetmenId
        FROM inserted AS i
        JOIN dbo.Ders AS d ON d.DersId = i.DersId
        WHERE i.SinavId = @SinavId;

        IF EXISTS (SELECT 1 FROM dbo.fn_UygunGozetmenler(@SinavId) WHERE GozetmenId = @SorumluId)
            INSERT INTO dbo.SinavGozetmen (SinavId, GozetmenId) VALUES (@SinavId, @SorumluId);
        ELSE
            INSERT INTO dbo.Uyari (SinavId, GozetmenId, Mesaj)
            SELECT i.SinavId, g.GozetmenId,
                   CONCAT(N'K8: Dersin sorumlusu ', g.AdSoyad, N' otomatik atanamadı. Neden: ',
                          CASE WHEN g.Aktif = 0                                  THEN N'gözetmen pasif.'
                               WHEN dbo.fn_IzinliMi(g.GozetmenId, i.Tarih) = 1   THEN N'o gün izinli (K6).'
                               WHEN dbo.fn_AraYetersizMi(g.GozetmenId, i.SinavId) = 1 THEN N'aynı gün başka göreviyle arası yetersiz (K7).'
                               ELSE N'dönemlik görev süresi sınırı aşılıyor (K9).' END)
            FROM inserted AS i
            JOIN dbo.Gozetmen AS g ON g.GozetmenId = @SorumluId
            WHERE i.SinavId = @SinavId;

        SELECT @SinavId = MIN(SinavId) FROM inserted WHERE SinavId > @SinavId;
    END
END
GO

-- TRG 3 (K10): Sınav İptal durumuna geçince atamaları log'a yazar ve kaldırır.
-- Önce log, sonra silme: silindikten sonra neyin silindiğini bilemeyiz.
CREATE OR ALTER TRIGGER dbo.trg_Sinav_Iptal
ON dbo.Sinav
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Iptal TABLE (SinavId int PRIMARY KEY);
    INSERT INTO @Iptal (SinavId)
    SELECT i.SinavId
    FROM inserted AS i
    JOIN deleted AS d ON d.SinavId = i.SinavId
    WHERE i.Durum = N'İptal' AND d.Durum <> N'İptal';

    IF NOT EXISTS (SELECT 1 FROM @Iptal) RETURN;

    INSERT INTO dbo.IslemLog (IslemTuru, SinavId, Aciklama)
    SELECT N'Sınav İptal', SinavId, N'K10: Sınav iptal edildi.' FROM @Iptal;

    INSERT INTO dbo.IslemLog (IslemTuru, SinavId, Aciklama)
    SELECT N'Salon Kaldırıldı', ss.SinavId, CONCAT(N'K10: ', l.Bina, N' ', l.SalonAdi, N' ataması kaldırıldı.')
    FROM dbo.SinavSalon AS ss
    JOIN @Iptal AS t ON t.SinavId = ss.SinavId
    JOIN dbo.Salon AS l ON l.SalonId = ss.SalonId;

    INSERT INTO dbo.IslemLog (IslemTuru, SinavId, EskiGozetmenId, Aciklama)
    SELECT N'Gözetmen Kaldırıldı', sg.SinavId, sg.GozetmenId, CONCAT(N'K10: ', g.AdSoyad, N' ataması kaldırıldı.')
    FROM dbo.SinavGozetmen AS sg
    JOIN @Iptal AS t ON t.SinavId = sg.SinavId
    JOIN dbo.Gozetmen AS g ON g.GozetmenId = sg.GozetmenId;

    DELETE ss FROM dbo.SinavSalon    AS ss JOIN @Iptal AS t ON t.SinavId = ss.SinavId;
    DELETE sg FROM dbo.SinavGozetmen AS sg JOIN @Iptal AS t ON t.SinavId = sg.SinavId;
END
GO

-- TRG 4 (K11): Gözetmen değişince eski, yeni ve zaman log'a yazılır.
-- Zaman, IslemLog.IslemZamani sütununun varsayılan değerinden gelir.
CREATE OR ALTER TRIGGER dbo.trg_SinavGozetmen_DegisiklikLog
ON dbo.SinavGozetmen
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLog (IslemTuru, SinavId, EskiGozetmenId, YeniGozetmenId, Aciklama)
    SELECT N'Gözetmen Değişti', i.SinavId, d.GozetmenId, i.GozetmenId,
           CONCAT(N'K11: Eski: ', eski.AdSoyad, N', Yeni: ', yeni.AdSoyad)
    FROM inserted AS i
    JOIN deleted AS d ON d.SinavGozetmenId = i.SinavGozetmenId
    JOIN dbo.Gozetmen AS eski ON eski.GozetmenId = d.GozetmenId
    JOIN dbo.Gozetmen AS yeni ON yeni.GozetmenId = i.GozetmenId
    WHERE i.GozetmenId <> d.GozetmenId;
END
GO

-- TRG 5 (K6'nın diğer yönü): Görevi olan güne sonradan izin eklenemez.
CREATE OR ALTER TRIGGER dbo.trg_GozetmenIzin_Kontrol
ON dbo.GozetmenIzin
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.SinavGozetmen AS sg ON sg.GozetmenId = i.GozetmenId
        JOIN dbo.Sinav AS s ON s.SinavId = sg.SinavId AND s.Tarih = i.Tarih
    )
        THROW 50006, N'K6: Bu tarihte sınav göreviniz var, izin eklenemez. Önce görevin değiştirilmesi gerekir.', 1;
END
GO

-- TRG 6 (koruma): Ataması olan sınavın zamanı değiştirilemez, iptal edilen sınav geri alınamaz.
-- Yoksa K6/K7/K9, atama yapıldıktan sonra sınav saati değiştirilerek delinebilirdi.
CREATE OR ALTER TRIGGER dbo.trg_Sinav_ZamanKilidi
ON dbo.Sinav
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted AS i JOIN deleted AS d ON d.SinavId = i.SinavId
               WHERE d.Durum = N'İptal' AND i.Durum <> N'İptal')
        THROW 50010, N'İptal edilmiş sınav yeniden açılamaz.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        JOIN deleted AS d ON d.SinavId = i.SinavId
        WHERE (   i.Tarih <> d.Tarih OR i.BaslangicSaati <> d.BaslangicSaati
               OR i.SureDakika <> d.SureDakika OR i.DonemId <> d.DonemId)
          AND (   EXISTS (SELECT 1 FROM dbo.SinavGozetmen AS sg WHERE sg.SinavId = i.SinavId)
               OR EXISTS (SELECT 1 FROM dbo.SinavSalon    AS ss WHERE ss.SinavId = i.SinavId))
    )
        THROW 50000, N'Salon veya gözetmen ataması olan sınavın zamanı değiştirilemez.', 1;
END
GO

/* ==================== STORED PROCEDURE'LER ==================== */

-- SP 1 (Ekran 3): Sınavı Taslak olarak oluşturur. Sorumlu ataması trigger'dan gelir (K8).
CREATE OR ALTER PROCEDURE dbo.sp_SinavOlustur
    @DonemId int, @DersId int, @SinavTuru nvarchar(15), @Tarih date,
    @BaslangicSaati time(0), @SureDakika int, @OgrenciSayisi int,
    @SinavId int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.AkademikDonem
                   WHERE DonemId = @DonemId AND @Tarih BETWEEN BaslangicTarihi AND BitisTarihi)
        THROW 50000, N'Sınav tarihi seçilen akademik dönemin içinde olmalıdır.', 1;

    INSERT INTO dbo.Sinav (DonemId, DersId, SinavTuru, Tarih, BaslangicSaati, SureDakika, OgrenciSayisi)
    VALUES (@DonemId, @DersId, @SinavTuru, @Tarih, @BaslangicSaati, @SureDakika, @OgrenciSayisi);

    -- @@IDENTITY değil: o, trigger'ın eklediği SinavGozetmen satırının numarasını verirdi
    SET @SinavId = SCOPE_IDENTITY();
END
GO

-- SP 2 (Ekran 3): Taslak sınavı kesinleştirir
CREATE OR ALTER PROCEDURE dbo.sp_SinavKesinlestir
    @SinavId int
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Sinav WHERE SinavId = @SinavId AND Durum = N'Taslak')
        THROW 50000, N'Yalnızca Taslak durumundaki sınav kesinleştirilebilir.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.SinavSalon WHERE SinavId = @SinavId)
       OR NOT EXISTS (SELECT 1 FROM dbo.SinavGozetmen WHERE SinavId = @SinavId)
        THROW 50000, N'Kesinleştirmek için en az bir salon ve bir gözetmen atanmış olmalıdır.', 1;

    UPDATE dbo.Sinav SET Durum = N'Kesinleşti' WHERE SinavId = @SinavId;
END
GO

-- SP 3 (Ekran 3): Sınavı iptal eder. Atamaları kaldırma ve log trigger'da (K10).
CREATE OR ALTER PROCEDURE dbo.sp_SinavIptal
    @SinavId int
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Sinav WHERE SinavId = @SinavId AND Durum <> N'İptal')
        THROW 50010, N'Sınav bulunamadı veya zaten iptal edilmiş.', 1;

    UPDATE dbo.Sinav SET Durum = N'İptal' WHERE SinavId = @SinavId;
END
GO

-- SP 4 (Ekran 4): Salonu sınava atar. Salon o an uygun listesinde değilse reddeder.
CREATE OR ALTER PROCEDURE dbo.sp_SalonAta
    @SinavId int, @SalonId int
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.fn_UygunSalonlar(@SinavId) WHERE SalonId = @SalonId)
        THROW 50000, N'Salon bu sınav için uygun değil (dolu, pasif veya sınav iptal).', 1;

    INSERT INTO dbo.SinavSalon (SinavId, SalonId) VALUES (@SinavId, @SalonId);
END
GO

-- SP 5 (Ekran 5): Gözetmen atar. K6/K7/K9 denetimi trigger'dadır.
CREATE OR ALTER PROCEDURE dbo.sp_GozetmenAta
    @SinavId int, @GozetmenId int
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.SinavGozetmen WHERE SinavId = @SinavId AND GozetmenId = @GozetmenId)
        THROW 50000, N'Bu gözetmen sınava zaten atanmış.', 1;

    INSERT INTO dbo.SinavGozetmen (SinavId, GozetmenId) VALUES (@SinavId, @GozetmenId);
END
GO

-- SP 6 (Ekran 5): Gözetmeni başkasıyla değiştirir.
-- Sil + ekle yerine UPDATE: böylece K11 trigger'ı eski ve yeniyi birlikte görür.
CREATE OR ALTER PROCEDURE dbo.sp_GozetmenDegistir
    @SinavId int, @EskiGozetmenId int, @YeniGozetmenId int
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.SinavGozetmen WHERE SinavId = @SinavId AND GozetmenId = @EskiGozetmenId)
        THROW 50000, N'Değiştirilecek gözetmen bu sınavda görevli değil.', 1;

    IF EXISTS (SELECT 1 FROM dbo.SinavGozetmen WHERE SinavId = @SinavId AND GozetmenId = @YeniGozetmenId)
        THROW 50000, N'Yeni gözetmen bu sınava zaten atanmış.', 1;

    UPDATE dbo.SinavGozetmen
    SET GozetmenId = @YeniGozetmenId
    WHERE SinavId = @SinavId AND GozetmenId = @EskiGozetmenId;
END
GO

-- SP 7 (Ekran 1): Kullanıcı adı ve şifre doğruysa kullanıcıyı döndürür, yanlışsa boş döner
CREATE OR ALTER PROCEDURE dbo.sp_GirisYap
    @KullaniciAdi nvarchar(30), @Sifre nvarchar(50)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT k.KullaniciId, k.KullaniciAdi, k.Rol, k.GozetmenId, g.AdSoyad
    FROM dbo.Kullanici AS k
    LEFT JOIN dbo.Gozetmen AS g ON g.GozetmenId = k.GozetmenId
    WHERE k.KullaniciAdi = @KullaniciAdi
      AND k.SifreHash = HASHBYTES('SHA2_256', CONCAT(@Sifre, k.SifreTuz));
END
GO

-- SP 8 (Ekran 6 ve Rapor a): Tarih aralığındaki görevler.
-- @GozetmenId verilirse tek kişinin görevleri (Görevlerim), verilmezse herkes (rapor).
CREATE OR ALTER PROCEDURE dbo.sp_GorevCizelgesi
    @Baslangic date, @Bitis date, @GozetmenId int = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT g.GozetmenId, g.Unvan, g.AdSoyad, v.SinavId, v.Tarih, v.BaslangicSaati, v.BitisSaati,
           v.DersKodu, v.DersAdi, v.SinavTuru, v.Salonlar, v.SureDakika, v.Durum
    FROM dbo.SinavGozetmen AS sg
    JOIN dbo.Gozetmen AS g ON g.GozetmenId = sg.GozetmenId
    JOIN dbo.vw_SinavDetay AS v ON v.SinavId = sg.SinavId
    WHERE v.Tarih BETWEEN @Baslangic AND @Bitis
      AND (@GozetmenId IS NULL OR g.GozetmenId = @GozetmenId)
    ORDER BY g.AdSoyad, v.Tarih, v.BaslangicSaati;
END
GO

-- SP 9 (Rapor b): Seçilen günde hangi salon hangi saatlerde dolu
CREATE OR ALTER PROCEDURE dbo.sp_SalonDoluluk
    @Tarih date
AS
BEGIN
    SET NOCOUNT ON;

    SELECT l.Bina, l.SalonAdi, l.Kapasite, s.BaslangicSaati, s.BitisSaati, d.DersKodu, d.DersAdi, s.OgrenciSayisi
    FROM dbo.SinavSalon AS ss
    JOIN dbo.Salon AS l ON l.SalonId = ss.SalonId
    JOIN dbo.Sinav AS s ON s.SinavId = ss.SinavId
    JOIN dbo.Ders  AS d ON d.DersId = s.DersId
    WHERE s.Tarih = @Tarih
    ORDER BY l.Bina, l.SalonAdi, s.BaslangicSaati;
END
GO

-- SP 10 (Rapor c): Gözetmen başına görev sayısı ve toplam süre. Görevi olmayanlar 0 ile listelenir.
CREATE OR ALTER PROCEDURE dbo.sp_GozetmenOzet
    @DonemId int
AS
BEGIN
    SET NOCOUNT ON;

    SELECT g.PersonelNo, g.Unvan, g.AdSoyad,
           COUNT(s.SinavId) AS GorevSayisi,
           dbo.fn_DonemGorevDakika(g.GozetmenId, @DonemId) AS ToplamDakika
    FROM dbo.Gozetmen AS g
    LEFT JOIN dbo.SinavGozetmen AS sg ON sg.GozetmenId = g.GozetmenId
    LEFT JOIN dbo.Sinav AS s ON s.SinavId = sg.SinavId AND s.DonemId = @DonemId
    GROUP BY g.GozetmenId, g.PersonelNo, g.Unvan, g.AdSoyad
    ORDER BY ToplamDakika DESC, g.AdSoyad;
END
GO

-- SP 11 (Ekran 2): Gözetmeni ve giriş hesabını birlikte ekler.
-- Transaction: ikisi birden eklenir ya da hiçbiri eklenmez.
CREATE OR ALTER PROCEDURE dbo.sp_GozetmenEkle
    @PersonelNo nvarchar(10), @AdSoyad nvarchar(60), @Unvan nvarchar(20),
    @BolumId int, @Aktif bit, @Sifre nvarchar(50)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;   -- hata olursa transaction tamamen geri alınır

    IF ISNULL(LEN(@Sifre), 0) < 6
        THROW 50000, N'Başlangıç şifresi en az 6 karakter olmalıdır.', 1;

    DECLARE @Tuz uniqueidentifier = NEWID();

    BEGIN TRANSACTION;
        INSERT INTO dbo.Gozetmen (PersonelNo, AdSoyad, Unvan, BolumId, Aktif)
        VALUES (@PersonelNo, @AdSoyad, @Unvan, @BolumId, @Aktif);

        INSERT INTO dbo.Kullanici (KullaniciAdi, SifreTuz, SifreHash, Rol, GozetmenId)
        VALUES (LOWER(@PersonelNo), @Tuz, HASHBYTES('SHA2_256', CONCAT(@Sifre, @Tuz)), N'Gozetmen', SCOPE_IDENTITY());
    COMMIT TRANSACTION;
END
GO

-- SP 12 (Ekran 2): Gözetmeni hesabı ve izinleriyle siler.
-- Görevi, log kaydı veya sorumlu olduğu ders varsa FOREIGN KEY reddeder ve hiçbir şey silinmez.
CREATE OR ALTER PROCEDURE dbo.sp_GozetmenSil
    @GozetmenId int
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;
        DELETE FROM dbo.Kullanici    WHERE GozetmenId = @GozetmenId;
        DELETE FROM dbo.GozetmenIzin WHERE GozetmenId = @GozetmenId;
        DELETE FROM dbo.Gozetmen     WHERE GozetmenId = @GozetmenId;
    COMMIT TRANSACTION;
END
GO
PRINT N'02 tamam: 6 fonksiyon, 1 view, 6 trigger, 12 stored procedure oluşturuldu.';
GO
