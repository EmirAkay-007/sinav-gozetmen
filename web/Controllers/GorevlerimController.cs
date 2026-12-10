// Ekran 6: Gözetmen yalnızca kendi görevlerini görür, kendi izin günlerini ekler ve siler
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Gozetmen")]
public class GorevlerimController : TemelController
{
    public GorevlerimController(Db db) : base(db) { }

    // Kimlik adres çubuğundan değil çerezden okunur; başkasının görevi veya izni istenemez
    private int GozetmenId => int.Parse(User.FindFirst("GozetmenId")!.Value);

    public IActionResult Index()
    {
        ViewBag.Izinler = _db.Tablo(
            "SELECT IzinId, Tarih, Aciklama FROM dbo.GozetmenIzin WHERE GozetmenId = @GozetmenId ORDER BY Tarih",
            ("@GozetmenId", GozetmenId));

        var gorevler = _db.Tablo("EXEC dbo.sp_GorevCizelgesi @Baslangic, @Bitis, @GozetmenId",
            ("@Baslangic", new DateTime(2000, 1, 1)), ("@Bitis", new DateTime(2100, 1, 1)), ("@GozetmenId", GozetmenId));
        return View(gorevler);
    }

    [HttpPost]
    public IActionResult IzinEkle(DateTime? tarih, string? aciklama)
    {
        // O gün görevi varsa trg_GozetmenIzin_Kontrol reddeder (K6)
        Dene(() => _db.Calistir("INSERT INTO dbo.GozetmenIzin (GozetmenId, Tarih, Aciklama) VALUES (@GozetmenId, @Tarih, @Aciklama)",
            ("@GozetmenId", GozetmenId), ("@Tarih", tarih), ("@Aciklama", aciklama)), "İzin günü eklendi.");
        return RedirectToAction("Index");
    }

    [HttpPost]
    public IActionResult IzinSil(int izinId)
    {
        // GozetmenId koşulu: formdaki numara değiştirilse bile başkasının izni silinemez
        Dene(() => _db.Calistir("DELETE FROM dbo.GozetmenIzin WHERE IzinId = @IzinId AND GozetmenId = @GozetmenId",
            ("@IzinId", izinId), ("@GozetmenId", GozetmenId)), "İzin günü silindi.");
        return RedirectToAction("Index");
    }
}
