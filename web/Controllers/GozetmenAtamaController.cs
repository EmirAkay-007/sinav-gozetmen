// Ekran 5: Seçilen sınava gözetmen atama, kaldırma ve değiştirme
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Koordinator")]
public class GozetmenAtamaController : TemelController
{
    public GozetmenAtamaController(Db db) : base(db) { }

    // hepsi = true: uygun olmayanlar da listelenir. Atanmaya çalışılınca veritabanı reddeder;
    // böylece K6, K7 ve K9'un hata mesajı ekranda gösterilebilir.
    public IActionResult Index(int? sinavId, bool hepsi = false)
    {
        SinavBilgisiYukle(sinavId);
        ViewBag.Hepsi = hepsi;
        if (sinavId != null)
        {
            ViewBag.Atananlar = _db.Tablo(@"
                SELECT g.GozetmenId, g.Unvan, g.AdSoyad
                FROM dbo.SinavGozetmen AS sg
                JOIN dbo.Gozetmen AS g ON g.GozetmenId = sg.GozetmenId
                WHERE sg.SinavId = @SinavId
                ORDER BY g.AdSoyad", ("@SinavId", sinavId));

            string sql = hepsi
                ? @"SELECT g.GozetmenId, g.Unvan, g.AdSoyad, b.BolumAdi, dbo.fn_DonemGorevDakika(g.GozetmenId, s.DonemId) AS DonemDakika
                    FROM dbo.Sinav AS s
                    CROSS JOIN dbo.Gozetmen AS g
                    JOIN dbo.Bolum AS b ON b.BolumId = g.BolumId
                    WHERE s.SinavId = @SinavId
                      AND NOT EXISTS (SELECT 1 FROM dbo.SinavGozetmen AS sg WHERE sg.SinavId = s.SinavId AND sg.GozetmenId = g.GozetmenId)
                    ORDER BY g.AdSoyad"
                : "SELECT * FROM dbo.fn_UygunGozetmenler(@SinavId) ORDER BY DonemDakika, AdSoyad";
            ViewBag.Adaylar = _db.Tablo(sql, ("@SinavId", sinavId));
        }
        return View();
    }

    [HttpPost]
    public IActionResult Ata(int sinavId, int gozetmenId, bool hepsi)
    {
        Dene(() => _db.Calistir("EXEC dbo.sp_GozetmenAta @SinavId, @GozetmenId",
            ("@SinavId", sinavId), ("@GozetmenId", gozetmenId)), "Gözetmen atandı.");
        return RedirectToAction("Index", new { sinavId, hepsi });
    }

    [HttpPost]
    public IActionResult Degistir(int sinavId, int eskiGozetmenId, int yeniGozetmenId, bool hepsi)
    {
        Dene(() => _db.Calistir("EXEC dbo.sp_GozetmenDegistir @SinavId, @EskiId, @YeniId",
            ("@SinavId", sinavId), ("@EskiId", eskiGozetmenId), ("@YeniId", yeniGozetmenId)),
            "Gözetmen değiştirildi, değişiklik log'a yazıldı (K11).");
        return RedirectToAction("Index", new { sinavId, hepsi });
    }

    [HttpPost]
    public IActionResult Kaldir(int sinavId, int gozetmenId, bool hepsi)
    {
        Dene(() => _db.Calistir("DELETE FROM dbo.SinavGozetmen WHERE SinavId = @SinavId AND GozetmenId = @GozetmenId",
            ("@SinavId", sinavId), ("@GozetmenId", gozetmenId)), "Gözetmen ataması kaldırıldı.");
        return RedirectToAction("Index", new { sinavId, hepsi });
    }
}
