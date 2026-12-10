// Ekran 2 (Tanımlar): Ders. Sorumlu öğretim elemanı gözetmenler arasından seçilir (K8 bunu kullanır).
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Koordinator")]
public class DersController : TemelController
{
    public DersController(Db db) : base(db) { }

    public IActionResult Index(int? id)
    {
        if (id != null)
        {
            var secilen = _db.Tablo("SELECT * FROM dbo.Ders WHERE DersId = @Id", ("@Id", id));
            if (secilen.Rows.Count == 1) ViewBag.Duzenlenen = secilen.Rows[0];
        }

        // Formdaki açılır listeler
        ViewBag.Bolumler = _db.Tablo("SELECT BolumId, BolumAdi FROM dbo.Bolum ORDER BY BolumAdi");
        ViewBag.Gozetmenler = _db.Tablo("SELECT GozetmenId, Unvan, AdSoyad FROM dbo.Gozetmen ORDER BY AdSoyad");

        return View(_db.Tablo(@"
            SELECT d.DersId, d.DersKodu, d.DersAdi, d.Sinif, d.Sube, b.BolumAdi, g.Unvan, g.AdSoyad
            FROM dbo.Ders AS d
            JOIN dbo.Bolum AS b ON b.BolumId = d.BolumId
            JOIN dbo.Gozetmen AS g ON g.GozetmenId = d.SorumluGozetmenId
            ORDER BY d.DersKodu, d.Sube"));
    }

    // dersId = 0 ise yeni kayıt, değilse güncelleme
    [HttpPost]
    public IActionResult Kaydet(int dersId, string? dersKodu, string? dersAdi, int? bolumId, int? sinif, string? sube, int? sorumluGozetmenId)
    {
        string sql = dersId == 0
            ? "INSERT INTO dbo.Ders (DersKodu, DersAdi, BolumId, Sinif, Sube, SorumluGozetmenId) VALUES (@Kod, @Ad, @BolumId, @Sinif, @Sube, @SorumluId)"
            : "UPDATE dbo.Ders SET DersKodu = @Kod, DersAdi = @Ad, BolumId = @BolumId, Sinif = @Sinif, Sube = @Sube, SorumluGozetmenId = @SorumluId WHERE DersId = @DersId";

        Dene(() => _db.Calistir(sql,
            ("@DersId", dersId), ("@Kod", dersKodu), ("@Ad", dersAdi), ("@BolumId", bolumId),
            ("@Sinif", sinif), ("@Sube", sube), ("@SorumluId", sorumluGozetmenId)), "Ders kaydedildi.");
        return RedirectToAction("Index");
    }

    [HttpPost]
    public IActionResult Sil(int dersId)
    {
        Dene(() => _db.Calistir("DELETE FROM dbo.Ders WHERE DersId = @DersId", ("@DersId", dersId)), "Ders silindi.");
        return RedirectToAction("Index");
    }
}
