/* ============================================================
   04 - KURAL TESTLERİ (K6-K11)
   Her kural için önce İHLAL, sonra UYGUN işlem denenir.
   Kendi test kayıtlarını (TEST...) oluşturur, sonunda siler.
   İstediğin kadar çalıştırabilirsin. Beklenen: bütün satırlarda GEÇTİ.
   ============================================================ */
USE SinavGozetmenDB;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.zz_TestTemizle
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @S TABLE (SinavId int PRIMARY KEY);
    INSERT INTO @S SELECT s.SinavId FROM dbo.Sinav AS s JOIN dbo.Ders AS d ON d.DersId = s.DersId WHERE d.DersKodu = N'TEST';
    DELETE FROM dbo.IslemLog      WHERE SinavId IN (SELECT SinavId FROM @S);
    DELETE FROM dbo.Uyari         WHERE SinavId IN (SELECT SinavId FROM @S);
    DELETE FROM dbo.SinavSalon    WHERE SinavId IN (SELECT SinavId FROM @S);
    DELETE FROM dbo.SinavGozetmen WHERE SinavId IN (SELECT SinavId FROM @S);
    DELETE FROM dbo.Sinav         WHERE SinavId IN (SELECT SinavId FROM @S);
    DELETE FROM dbo.Ders          WHERE DersKodu = N'TEST';
    DELETE FROM dbo.GozetmenIzin  WHERE GozetmenId IN (SELECT GozetmenId FROM dbo.Gozetmen WHERE PersonelNo LIKE N'TEST%');
    DELETE FROM dbo.Gozetmen      WHERE PersonelNo LIKE N'TEST%';
END
GO
EXEC dbo.zz_TestTemizle;
GO

DECLARE @Sonuc TABLE (Sira int IDENTITY(1,1), Kural nvarchar(5), Deneme nvarchar(120), Sonuc nvarchar(10), Mesaj nvarchar(400));
DECLARE @A int, @B int, @C int, @D int, @Ders int, @Donem int, @i int, @n int, @Gun date;
DECLARE @e1 int, @e2 int, @e3 int, @e4 int, @e5 int, @e6 int, @e7 int;

/* ---------- Hazırlık: 4 test gözetmeni, 1 ders (sorumlusu TEST C) ---------- */
INSERT INTO dbo.Gozetmen (PersonelNo, AdSoyad, Unvan, BolumId)
VALUES (N'TESTA', N'Test A', N'Arş. Gör.', 1), (N'TESTB', N'Test B', N'Arş. Gör.', 1),
       (N'TESTC', N'Test C', N'Doç. Dr.', 1),  (N'TESTD', N'Test D', N'Arş. Gör.', 1);
SELECT @A = GozetmenId FROM dbo.Gozetmen WHERE PersonelNo = N'TESTA';
SELECT @B = GozetmenId FROM dbo.Gozetmen WHERE PersonelNo = N'TESTB';
SELECT @C = GozetmenId FROM dbo.Gozetmen WHERE PersonelNo = N'TESTC';
SELECT @D = GozetmenId FROM dbo.Gozetmen WHERE PersonelNo = N'TESTD';
INSERT INTO dbo.Ders (DersKodu, DersAdi, BolumId, Sinif, Sube, SorumluGozetmenId) VALUES (N'TEST', N'Test Dersi', 1, 1, N'T', @C);
SET @Ders = SCOPE_IDENTITY();
SELECT @Donem = DonemId FROM dbo.AkademikDonem WHERE AkademikYil = N'2026-2027' AND Donem = N'Bahar';

EXEC dbo.sp_SinavOlustur @Donem, @Ders, N'Vize', '2027-04-05', '10:00', 60, 30, @e1 OUTPUT;
EXEC dbo.sp_SinavOlustur @Donem, @Ders, N'Vize', '2027-04-06', '10:00', 60, 30, @e2 OUTPUT;
EXEC dbo.sp_SinavOlustur @Donem, @Ders, N'Vize', '2027-04-07', '10:00', 60, 30, @e3 OUTPUT;  -- 10:00-11:00
EXEC dbo.sp_SinavOlustur @Donem, @Ders, N'Vize', '2027-04-07', '11:20', 60, 30, @e4 OUTPUT;  -- ara 20 dk
EXEC dbo.sp_SinavOlustur @Donem, @Ders, N'Vize', '2027-04-07', '11:30', 60, 30, @e5 OUTPUT;  -- ara 30 dk

/* ---------- K6: izin günü ---------- */
INSERT INTO dbo.GozetmenIzin (GozetmenId, Tarih) VALUES (@A, '2027-04-05');
BEGIN TRY
    EXEC dbo.sp_GozetmenAta @e1, @A;
    INSERT INTO @Sonuc VALUES (N'K6', N'İhlal: izinli gözetmeni ata', N'KALDI', N'Reddedilmedi');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K6', N'İhlal: izinli gözetmeni ata', IIF(ERROR_NUMBER() = 50006, N'GEÇTİ', N'KALDI'), ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_GozetmenAta @e2, @A;
    INSERT INTO @Sonuc VALUES (N'K6', N'Uygun: izinli olmadığı güne ata', N'GEÇTİ', N'Atandı');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K6', N'Uygun: izinli olmadığı güne ata', N'KALDI', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    INSERT INTO dbo.GozetmenIzin (GozetmenId, Tarih) VALUES (@A, '2027-04-06');
    INSERT INTO @Sonuc VALUES (N'K6', N'İhlal: görevi olan güne izin ekle', N'KALDI', N'Reddedilmedi');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K6', N'İhlal: görevi olan güne izin ekle', IIF(ERROR_NUMBER() = 50006, N'GEÇTİ', N'KALDI'), ERROR_MESSAGE());
END CATCH;

/* ---------- K7: iki görev arası en az 30 dakika ---------- */
EXEC dbo.sp_GozetmenAta @e3, @A;
BEGIN TRY
    -- Bilerek SP yerine doğrudan INSERT: kuralın veritabanında olduğunu gösterir
    INSERT INTO dbo.SinavGozetmen (SinavId, GozetmenId) VALUES (@e4, @A);
    INSERT INTO @Sonuc VALUES (N'K7', N'İhlal: 20 dk ara (doğrudan INSERT)', N'KALDI', N'Reddedilmedi');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K7', N'İhlal: 20 dk ara (doğrudan INSERT)', IIF(ERROR_NUMBER() = 50007, N'GEÇTİ', N'KALDI'), ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_GozetmenAta @e5, @A;
    INSERT INTO @Sonuc VALUES (N'K7', N'Uygun: tam 30 dk ara', N'GEÇTİ', N'Atandı');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K7', N'Uygun: tam 30 dk ara', N'KALDI', ERROR_MESSAGE());
END CATCH;

/* ---------- K8: sorumlu otomatik atanır ---------- */
INSERT INTO @Sonuc
SELECT N'K8', N'Uygun: sınav açılınca sorumlu (Test C) atandı', IIF(COUNT(*) = 1, N'GEÇTİ', N'KALDI'), CONCAT(N'Atama sayısı: ', COUNT(*))
FROM dbo.SinavGozetmen WHERE SinavId = @e1 AND GozetmenId = @C;

INSERT INTO dbo.GozetmenIzin (GozetmenId, Tarih) VALUES (@C, '2027-04-08');
EXEC dbo.sp_SinavOlustur @Donem, @Ders, N'Vize', '2027-04-08', '10:00', 60, 30, @e6 OUTPUT;
INSERT INTO @Sonuc
SELECT N'K8', N'Sorumlu izinli: sınav oluştu, atanmadı, uyarı yazıldı',
       IIF(@e6 IS NOT NULL AND COUNT(*) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.SinavGozetmen WHERE SinavId = @e6), N'GEÇTİ', N'KALDI'),
       MAX(Mesaj)
FROM dbo.Uyari WHERE SinavId = @e6;

/* ---------- K9: dönemde en fazla 1200 dakika ---------- */
BEGIN TRY
    SET @i = 0;
    WHILE @i < 6          -- 6 x 200 dk = tam 1200 dk
    BEGIN
        SET @Gun = DATEADD(DAY, @i, CAST('2027-05-03' AS date));
        EXEC dbo.sp_SinavOlustur @Donem, @Ders, N'Final', @Gun, '09:00', 200, 30, @e7 OUTPUT;
        EXEC dbo.sp_GozetmenAta @e7, @D;
        SET @i = @i + 1;
    END;
    SET @n = dbo.fn_DonemGorevDakika(@D, @Donem);
    INSERT INTO @Sonuc VALUES (N'K9', N'Uygun: toplam tam 1200 dk', IIF(@n = 1200, N'GEÇTİ', N'KALDI'), CONCAT(N'Toplam: ', @n));
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K9', N'Uygun: toplam tam 1200 dk', N'KALDI', ERROR_MESSAGE());
END CATCH;

EXEC dbo.sp_SinavOlustur @Donem, @Ders, N'Final', '2027-05-12', '09:00', 30, 30, @e7 OUTPUT;
BEGIN TRY
    EXEC dbo.sp_GozetmenAta @e7, @D;
    INSERT INTO @Sonuc VALUES (N'K9', N'İhlal: 1200 dk üstüne 30 dk daha', N'KALDI', N'Reddedilmedi');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K9', N'İhlal: 1200 dk üstüne 30 dk daha', IIF(ERROR_NUMBER() = 50009, N'GEÇTİ', N'KALDI'), ERROR_MESSAGE());
END CATCH;

/* ---------- K11: değişiklik log'u ---------- */
INSERT INTO dbo.GozetmenIzin (GozetmenId, Tarih) VALUES (@B, '2027-04-07');
BEGIN TRY
    EXEC dbo.sp_GozetmenDegistir @e3, @A, @B;
    INSERT INTO @Sonuc VALUES (N'K11', N'İhlal: yerine izinli gözetmen koy', N'KALDI', N'Reddedilmedi');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    SELECT @n = COUNT(*) FROM dbo.IslemLog WHERE SinavId = @e3;   -- reddedilen değişiklik log'a da yazılmamalı
    INSERT INTO @Sonuc VALUES (N'K11', N'İhlal: yerine izinli gözetmen koy',
        IIF(ERROR_NUMBER() = 50006 AND @n = 0, N'GEÇTİ', N'KALDI'), ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_GozetmenDegistir @e2, @A, @B;
    INSERT INTO @Sonuc
    SELECT N'K11', N'Uygun: A yerine B, log yazıldı', IIF(COUNT(*) = 1, N'GEÇTİ', N'KALDI'), MAX(CONCAT(CONVERT(nvarchar(19), IslemZamani, 120), N' ', Aciklama))
    FROM dbo.IslemLog WHERE SinavId = @e2 AND EskiGozetmenId = @A AND YeniGozetmenId = @B;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K11', N'Uygun: A yerine B, log yazıldı', N'KALDI', ERROR_MESSAGE());
END CATCH;

/* ---------- K10: iptal ---------- */
BEGIN TRY
    EXEC dbo.sp_SalonAta @e2, 1;
    EXEC dbo.sp_SinavIptal @e2;      -- beklenen log: 1 iptal + 1 salon + 2 gözetmen (B ve C)
    SELECT @n = COUNT(*) FROM dbo.IslemLog WHERE SinavId = @e2 AND Aciklama LIKE N'K10:%';
    SELECT @i = (SELECT COUNT(*) FROM dbo.SinavSalon WHERE SinavId = @e2)
              + (SELECT COUNT(*) FROM dbo.SinavGozetmen WHERE SinavId = @e2);
    INSERT INTO @Sonuc VALUES (N'K10', N'Uygun: iptalde atamalar kalktı, log yazıldı',
        IIF(@n = 4 AND @i = 0, N'GEÇTİ', N'KALDI'),
        CONCAT(N'Log satırı: ', @n, N', kalan atama: ', @i));
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K10', N'Uygun: iptalde atamalar kalktı, log yazıldı', N'KALDI', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_GozetmenAta @e2, @A;
    INSERT INTO @Sonuc VALUES (N'K10', N'İhlal: iptal sınava gözetmen ata', N'KALDI', N'Reddedilmedi');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'K10', N'İhlal: iptal sınava gözetmen ata', IIF(ERROR_NUMBER() = 50010, N'GEÇTİ', N'KALDI'), ERROR_MESSAGE());
END CATCH;

/* ---------- Koruma: ataması olan sınavın saati değişmez ---------- */
BEGIN TRY
    UPDATE dbo.Sinav SET BaslangicSaati = '10:45' WHERE SinavId = @e3;
    INSERT INTO @Sonuc VALUES (N'Ek', N'İhlal: ataması olan sınavın saatini değiştir', N'KALDI', N'Reddedilmedi');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    INSERT INTO @Sonuc VALUES (N'Ek', N'İhlal: ataması olan sınavın saatini değiştir', IIF(ERROR_NUMBER() = 50000, N'GEÇTİ', N'KALDI'), ERROR_MESSAGE());
END CATCH;

SELECT Sira, Kural, Deneme, Sonuc, Mesaj FROM @Sonuc ORDER BY Sira;
GO
EXEC dbo.zz_TestTemizle;
DROP PROCEDURE dbo.zz_TestTemizle;
GO
