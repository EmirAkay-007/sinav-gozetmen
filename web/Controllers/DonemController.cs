// Ekran 2 (Tanımlar): Akademik dönem
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Koordinator")]
public class DonemController : TemelController
{
    public DonemController(Db db) : base(db) { }

    public IActionResult Index(int? id)
    {
        if (id != null)
        {
            var secilen = _db.Tablo("SELECT * FROM dbo.AkademikDonem WHERE DonemId = @Id", ("@Id", id));
            if (secilen.Rows.Count == 1) ViewBag.Duzenlenen = secilen.Rows[0];
        }
        return View(_db.Tablo("SELECT * FROM dbo.AkademikDonem ORDER BY BaslangicTarihi DESC"));
    }

    // donemId = 0 ise yeni kayıt, değilse güncelleme
    [HttpPost]
    public IActionResult Kaydet(int donemId, string? akademikYil, string? donem, DateTime? baslangicTarihi, DateTime? bitisTarihi)
    {
        string sql = donemId == 0
            ? "INSERT INTO dbo.AkademikDonem (AkademikYil, Donem, BaslangicTarihi, BitisTarihi) VALUES (@Yil, @Donem, @Baslangic, @Bitis)"
            : "UPDATE dbo.AkademikDonem SET AkademikYil = @Yil, Donem = @Donem, BaslangicTarihi = @Baslangic, BitisTarihi = @Bitis WHERE DonemId = @DonemId";

        Dene(() => _db.Calistir(sql,
            ("@DonemId", donemId), ("@Yil", akademikYil), ("@Donem", donem),
            ("@Baslangic", baslangicTarihi), ("@Bitis", bitisTarihi)), "Dönem kaydedildi.");
        return RedirectToAction("Index");
    }

    [HttpPost]
    public IActionResult Sil(int donemId)
    {
        Dene(() => _db.Calistir("DELETE FROM dbo.AkademikDonem WHERE DonemId = @DonemId", ("@DonemId", donemId)), "Dönem silindi.");
        return RedirectToAction("Index");
    }
}
