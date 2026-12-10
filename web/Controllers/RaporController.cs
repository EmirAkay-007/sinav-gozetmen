// Ekran 7: Raporlar. Hesaplar veritabanında yapılır; burada yalnızca hangi sütunun
// hangi başlıkla gösterileceği seçilir. Bütün raporlar aynı görünümü (Index.cshtml) kullanır.
using System.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Koordinator")]
public class RaporController : TemelController
{
    public RaporController(Db db) : base(db) { }

    public IActionResult Index() => RedirectToAction("Gorev");

    // (a) Gözetmen görev çizelgesi, tarih aralığı seçilerek
    public IActionResult Gorev(DateTime? baslangic, DateTime? bitis)
    {
        // Aralık seçilmediyse bütün sınavları kapsayan aralık kullanılır
        DataRow sinir = _db.Tablo("SELECT MIN(Tarih) AS Ilk, MAX(Tarih) AS Son FROM dbo.Sinav WHERE Durum <> N'İptal'").Rows[0];
        baslangic ??= sinir["Ilk"] as DateTime? ?? DateTime.Today;
        bitis ??= sinir["Son"] as DateTime? ?? DateTime.Today;
        ViewBag.Baslangic = baslangic;
        ViewBag.Bitis = bitis;

        var tablo = _db.Tablo("EXEC dbo.sp_GorevCizelgesi @Baslangic, @Bitis", ("@Baslangic", baslangic), ("@Bitis", bitis));
        return Goster("Gorev", "Gözetmen görev çizelgesi", tablo,
            ("Unvan", "Unvan"), ("AdSoyad", "Gözetmen"), ("Tarih", "Tarih"), ("BaslangicSaati", "Başlangıç"), ("BitisSaati", "Bitiş"),
            ("DersKodu", "Ders"), ("SinavTuru", "Tür"), ("Salonlar", "Salon"));
    }

    // (b) Seçilen gün hangi salon hangi saatlerde dolu
    public IActionResult Salon(DateTime? gun)
    {
        // Gün seçilmediyse salonu belli olan en yakın sınav günü açılır
        DataRow yakin = _db.Tablo(@"
            SELECT MIN(s.Tarih) AS Gun
            FROM dbo.Sinav AS s
            JOIN dbo.SinavSalon AS ss ON ss.SinavId = s.SinavId
            WHERE s.Tarih >= CAST(GETDATE() AS date)").Rows[0];
        gun ??= yakin["Gun"] as DateTime? ?? DateTime.Today;
        ViewBag.Gun = gun;

        var tablo = _db.Tablo("EXEC dbo.sp_SalonDoluluk @Gun", ("@Gun", gun));
        return Goster("Salon", "Salon doluluk raporu", tablo,
            ("Bina", "Bina"), ("SalonAdi", "Salon"), ("BaslangicSaati", "Başlangıç"), ("BitisSaati", "Bitiş"),
            ("DersKodu", "Ders"), ("DersAdi", "Ders adı"), ("OgrenciSayisi", "Öğrenci"), ("Kapasite", "Kapasite"));
    }

    // (c) Gözetmen başına görev sayısı ve toplam süre
    public IActionResult Ozet(int? donemId)
    {
        var donemler = _db.Tablo("SELECT DonemId, AkademikYil, Donem FROM dbo.AkademikDonem ORDER BY BaslangicTarihi DESC");
        if (donemId == null)
        {
            // Dönem seçilmediyse bugünün içinde olduğu dönem açılır
            var bugunku = _db.Tablo("SELECT DonemId FROM dbo.AkademikDonem WHERE CAST(GETDATE() AS date) BETWEEN BaslangicTarihi AND BitisTarihi");
            if (bugunku.Rows.Count > 0) donemId = (int)bugunku.Rows[0]["DonemId"];
            else if (donemler.Rows.Count > 0) donemId = (int)donemler.Rows[0]["DonemId"];
        }
        ViewBag.Donemler = donemler;
        ViewBag.DonemId = donemId;

        var tablo = _db.Tablo("EXEC dbo.sp_GozetmenOzet @DonemId", ("@DonemId", donemId));
        return Goster("Ozet", "Gözetmen başına görev sayısı ve süresi", tablo,
            ("PersonelNo", "Personel no"), ("Unvan", "Unvan"), ("AdSoyad", "Gözetmen"),
            ("GorevSayisi", "Görev sayısı"), ("ToplamDakika", "Toplam süre (dk)"));
    }

    // (d) Salonu veya gözetmeni eksik sınavlar. "Eksik" tanımı vw_SinavDetay içindedir.
    public IActionResult Eksik()
    {
        var tablo = _db.Tablo(@"
            SELECT Tarih, BaslangicSaati, DersKodu, SinavTuru, OgrenciSayisi, ToplamKapasite, GozetmenSayisi, GerekliGozetmen,
                   CASE WHEN SalonEksik = 1 AND GozetmenEksik = 1 THEN N'Salon ve gözetmen'
                        WHEN SalonEksik = 1 THEN N'Salon'
                        ELSE N'Gözetmen' END AS Eksik
            FROM dbo.vw_SinavDetay
            WHERE Durum <> N'İptal' AND (SalonEksik = 1 OR GozetmenEksik = 1)
            ORDER BY Tarih, BaslangicSaati");
        return Goster("Eksik", "Salonu veya gözetmeni eksik sınavlar", tablo,
            ("Tarih", "Tarih"), ("BaslangicSaati", "Saat"), ("DersKodu", "Ders"), ("SinavTuru", "Tür"),
            ("OgrenciSayisi", "Öğrenci"), ("ToplamKapasite", "Kapasite"),
            ("GozetmenSayisi", "Gözetmen"), ("GerekliGozetmen", "Gereken"), ("Eksik", "Eksik olan"));
    }

    // Ek: işlem log'u (K10, K11) ve uyarılar (K8) tek listede, en yeni üstte
    public IActionResult Log()
    {
        var tablo = _db.Tablo(@"
            SELECT k.Zaman, k.Tur, k.Aciklama, CONCAT(d.DersKodu, N' ', s.SinavTuru) AS Sinav
            FROM (SELECT IslemZamani AS Zaman, IslemTuru AS Tur, SinavId, Aciklama, LogId AS Sira FROM dbo.IslemLog
                  UNION ALL
                  SELECT Zaman, N'Uyarı', SinavId, Mesaj, UyariId FROM dbo.Uyari) AS k
            JOIN dbo.Sinav AS s ON s.SinavId = k.SinavId
            JOIN dbo.Ders AS d ON d.DersId = s.DersId
            ORDER BY k.Zaman DESC, k.Sira DESC");
        return Goster("Log", "İşlem kayıtları ve uyarılar", tablo,
            ("Zaman", "Zaman"), ("Tur", "Tür"), ("Sinav", "Sınav"), ("Aciklama", "Açıklama"));
    }

    private IActionResult Goster(string rapor, string baslik, DataTable tablo, params (string Kolon, string Baslik)[] sutunlar)
    {
        ViewBag.Rapor = rapor;
        ViewBag.Baslik = baslik;
        ViewBag.Sutunlar = sutunlar;
        return View("Index", tablo);
    }
}
