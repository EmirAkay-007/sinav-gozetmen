/* ============================================================
   01 - VERİTABANI VE TABLOLAR
   Proje A: Sınav Gözetmen ve Salon Atama Sistemi
   Öğrenci no: 240707032  |  S = 5, R = 6  |  Kurallar: K6-K11

   DİKKAT: Bu dosya SinavGozetmenDB veritabanını SİLİP baştan kurar.
   Çalıştırma sırası: 01 -> 02 -> 03 -> 04
   ============================================================ */
USE master;
GO
IF DB_ID(N'SinavGozetmenDB') IS NOT NULL
BEGIN
    ALTER DATABASE SinavGozetmenDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SinavGozetmenDB;
END
GO
-- Latin1 seçildi: Türkçe harmanlamada "sinavid" ile "SinavId" farklı ad sayılır
-- (I/ı, İ/i ayrımı). Türkçe karakterler nvarchar ile sorunsuz saklanır.
CREATE DATABASE SinavGozetmenDB COLLATE Latin1_General_100_CI_AS;
GO
USE SinavGozetmenDB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ---------- TANIM TABLOLARI ---------- */

CREATE TABLE dbo.AkademikDonem
(
    DonemId         int IDENTITY(1,1) NOT NULL CONSTRAINT PK_AkademikDonem PRIMARY KEY,
    AkademikYil     nvarchar(9)  NOT NULL,              -- örn. 2026-2027
    Donem           nvarchar(10) NOT NULL,
    BaslangicTarihi date         NOT NULL,
    BitisTarihi     date         NOT NULL,
    CONSTRAINT UQ_AkademikDonem UNIQUE (AkademikYil, Donem),
    CONSTRAINT CK_AkademikDonem_Donem CHECK (Donem IN (N'Güz', N'Bahar', N'Yaz')),
    CONSTRAINT CK_AkademikDonem_Tarih CHECK (BitisTarihi > BaslangicTarihi)
);

CREATE TABLE dbo.Bolum
(
    BolumId  int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Bolum PRIMARY KEY,
    BolumAdi nvarchar(60) NOT NULL CONSTRAINT UQ_Bolum UNIQUE
);

CREATE TABLE dbo.Gozetmen
(
    GozetmenId int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Gozetmen PRIMARY KEY,
    PersonelNo nvarchar(10) NOT NULL CONSTRAINT UQ_Gozetmen_PersonelNo UNIQUE,
    AdSoyad    nvarchar(60) NOT NULL,
    Unvan      nvarchar(20) NOT NULL,
    BolumId    int NOT NULL CONSTRAINT FK_Gozetmen_Bolum REFERENCES dbo.Bolum(BolumId),
    Aktif      bit NOT NULL CONSTRAINT DF_Gozetmen_Aktif DEFAULT (1)
);

CREATE TABLE dbo.Ders
(
    DersId            int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Ders PRIMARY KEY,
    DersKodu          nvarchar(10) NOT NULL,
    DersAdi           nvarchar(80) NOT NULL,
    BolumId           int          NOT NULL CONSTRAINT FK_Ders_Bolum REFERENCES dbo.Bolum(BolumId),
    Sinif             tinyint      NOT NULL CONSTRAINT CK_Ders_Sinif CHECK (Sinif BETWEEN 1 AND 6),
    Sube              nvarchar(5)  NOT NULL,
    -- K8 bu sütunu okur: sınav açılınca bu kişi otomatik gözetmen olur
    SorumluGozetmenId int          NOT NULL CONSTRAINT FK_Ders_Gozetmen REFERENCES dbo.Gozetmen(GozetmenId),
    CONSTRAINT UQ_Ders UNIQUE (DersKodu, Sube)
);

CREATE TABLE dbo.Salon
(
    SalonId  int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Salon PRIMARY KEY,
    SalonAdi nvarchar(20) NOT NULL,
    Bina     nvarchar(40) NOT NULL,
    Kat      smallint     NOT NULL,
    Kapasite int          NOT NULL CONSTRAINT CK_Salon_Kapasite CHECK (Kapasite > 0),
    Aktif    bit          NOT NULL CONSTRAINT DF_Salon_Aktif DEFAULT (1),
    CONSTRAINT UQ_Salon UNIQUE (Bina, SalonAdi)
);

CREATE TABLE dbo.Kullanici
(
    KullaniciId  int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Kullanici PRIMARY KEY,
    KullaniciAdi nvarchar(30)     NOT NULL CONSTRAINT UQ_Kullanici UNIQUE,
    SifreTuz     uniqueidentifier NOT NULL CONSTRAINT DF_Kullanici_Tuz DEFAULT (NEWID()),
    SifreHash    varbinary(32)    NOT NULL,             -- SHA2_256(şifre + tuz)
    Rol          nvarchar(15)     NOT NULL,
    GozetmenId   int              NULL CONSTRAINT FK_Kullanici_Gozetmen REFERENCES dbo.Gozetmen(GozetmenId),
    -- Gözetmen rolü mutlaka bir gözetmen kaydına bağlıdır, koordinatör bağlı değildir
    CONSTRAINT CK_Kullanici_Rol CHECK
    (   (Rol = N'Koordinator' AND GozetmenId IS NULL)
     OR (Rol = N'Gozetmen'    AND GozetmenId IS NOT NULL) )
);

-- Kurallardaki sayılar koda gömülmez, buradan okunur
CREATE TABLE dbo.Ayarlar
(
    AyarAdi  nvarchar(50)  NOT NULL CONSTRAINT PK_Ayarlar PRIMARY KEY,
    Deger    int           NOT NULL,
    Aciklama nvarchar(200) NOT NULL
);

/* ---------- İŞLEM TABLOLARI ---------- */

CREATE TABLE dbo.GozetmenIzin
(
    IzinId     int IDENTITY(1,1) NOT NULL CONSTRAINT PK_GozetmenIzin PRIMARY KEY,
    GozetmenId int  NOT NULL CONSTRAINT FK_GozetmenIzin_Gozetmen REFERENCES dbo.Gozetmen(GozetmenId),
    Tarih      date NOT NULL,                           -- her satır bir izin günü
    Aciklama   nvarchar(100) NULL,
    CONSTRAINT UQ_GozetmenIzin UNIQUE (GozetmenId, Tarih)
);

CREATE TABLE dbo.Sinav
(
    SinavId        int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Sinav PRIMARY KEY,
    DonemId        int          NOT NULL CONSTRAINT FK_Sinav_Donem REFERENCES dbo.AkademikDonem(DonemId),
    DersId         int          NOT NULL CONSTRAINT FK_Sinav_Ders  REFERENCES dbo.Ders(DersId),
    SinavTuru      nvarchar(15) NOT NULL CONSTRAINT CK_Sinav_Tur   CHECK (SinavTuru IN (N'Vize', N'Final', N'Bütünleme')),
    Tarih          date         NOT NULL,
    BaslangicSaati time(0)      NOT NULL,
    SureDakika     int          NOT NULL CONSTRAINT CK_Sinav_Sure  CHECK (SureDakika > 0),
    -- Bitiş saklanmaz, hesaplanır: başlangıç + süre
    BitisSaati     AS DATEADD(MINUTE, SureDakika, BaslangicSaati),
    OgrenciSayisi  int          NOT NULL CONSTRAINT CK_Sinav_Ogrenci CHECK (OgrenciSayisi > 0),
    Durum          nvarchar(10) NOT NULL CONSTRAINT DF_Sinav_Durum DEFAULT (N'Taslak')
                                         CONSTRAINT CK_Sinav_Durum CHECK (Durum IN (N'Taslak', N'Kesinleşti', N'İptal')),
    -- Sınav aynı gün içinde bitmelidir (gece yarısını aşamaz)
    CONSTRAINT CK_Sinav_AyniGun CHECK
        (DATEPART(HOUR, BaslangicSaati) * 60 + DATEPART(MINUTE, BaslangicSaati) + SureDakika < 1440)
);

-- Sınav-salon: çoka-çok ilişki (bir sınav birden fazla salonda yapılabilir)
CREATE TABLE dbo.SinavSalon
(
    SinavId int NOT NULL CONSTRAINT FK_SinavSalon_Sinav REFERENCES dbo.Sinav(SinavId),
    SalonId int NOT NULL CONSTRAINT FK_SinavSalon_Salon REFERENCES dbo.Salon(SalonId),
    CONSTRAINT PK_SinavSalon PRIMARY KEY (SinavId, SalonId)
);

-- Sınav-gözetmen: çoka-çok ilişki. Ayrı bir kimlik sütunu var, çünkü K11'de
-- gözetmen değişince eski ve yeni satırı bu değişmeyen kimlikle eşleştiriyoruz.
CREATE TABLE dbo.SinavGozetmen
(
    SinavGozetmenId int IDENTITY(1,1) NOT NULL CONSTRAINT PK_SinavGozetmen PRIMARY KEY,
    SinavId         int NOT NULL CONSTRAINT FK_SinavGozetmen_Sinav    REFERENCES dbo.Sinav(SinavId),
    GozetmenId      int NOT NULL CONSTRAINT FK_SinavGozetmen_Gozetmen REFERENCES dbo.Gozetmen(GozetmenId),
    CONSTRAINT UQ_SinavGozetmen UNIQUE (SinavId, GozetmenId)
);

CREATE TABLE dbo.IslemLog
(
    LogId          int IDENTITY(1,1) NOT NULL CONSTRAINT PK_IslemLog PRIMARY KEY,
    IslemZamani    datetime2(0)  NOT NULL CONSTRAINT DF_IslemLog_Zaman DEFAULT (SYSDATETIME()),
    IslemTuru      nvarchar(30)  NOT NULL,
    SinavId        int           NOT NULL CONSTRAINT FK_IslemLog_Sinav REFERENCES dbo.Sinav(SinavId),
    EskiGozetmenId int           NULL CONSTRAINT FK_IslemLog_Eski REFERENCES dbo.Gozetmen(GozetmenId),
    YeniGozetmenId int           NULL CONSTRAINT FK_IslemLog_Yeni REFERENCES dbo.Gozetmen(GozetmenId),
    Aciklama       nvarchar(300) NOT NULL
);

CREATE TABLE dbo.Uyari
(
    UyariId    int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Uyari PRIMARY KEY,
    Zaman      datetime2(0)  NOT NULL CONSTRAINT DF_Uyari_Zaman DEFAULT (SYSDATETIME()),
    SinavId    int           NOT NULL CONSTRAINT FK_Uyari_Sinav    REFERENCES dbo.Sinav(SinavId),
    GozetmenId int           NULL     CONSTRAINT FK_Uyari_Gozetmen REFERENCES dbo.Gozetmen(GozetmenId),
    Mesaj      nvarchar(300) NOT NULL
);
GO

-- Bir gözetmenin en fazla bir kullanıcı hesabı olabilir (koordinatörlerde NULL olduğu için filtreli)
CREATE UNIQUE INDEX UX_Kullanici_Gozetmen ON dbo.Kullanici(GozetmenId) WHERE GozetmenId IS NOT NULL;
GO
PRINT N'01 tamam: veritabanı ve 13 tablo oluşturuldu.';
GO
