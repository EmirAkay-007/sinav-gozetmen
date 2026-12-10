// Ekran 2 (Tanımlar): Gözetmen. Yeni gözetmenle birlikte giriş hesabı da açılır.
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Koordinator")]
public class GozetmenController : TemelController
{
    public GozetmenController(Db db) : base(db) { }

    public IActionResult Index(int? id)
    {
        if (id != null)
        {
            var secilen = _db.Tablo("SELECT * FROM dbo.Gozetmen WHERE GozetmenId = @Id", ("@Id", id));
            if (secilen.Rows.Count == 1) ViewBag.Duzenlenen = secilen.Rows[0];
        }
        ViewBag.Bolumler = _db.Tablo("SELECT BolumId, BolumAdi FROM dbo.Bolum ORDER BY BolumAdi");

        return View(_db.Tablo(@"
            SELECT g.GozetmenId, g.PersonelNo, g.Unvan, g.AdSoyad, g.Aktif, b.BolumAdi
            FROM dbo.Gozetmen AS g
            JOIN dbo.Bolum AS b ON b.BolumId = g.BolumId
            ORDER BY g.PersonelNo"));
    }

    [HttpPost]
    public IActionResult Kaydet(int gozetmenId, string? personelNo, string? adSoyad, string? unvan, int? bolumId, bool aktif, string? sifre)
    {
        if (gozetmenId == 0)
        {
            // Gözetmen ve kullanıcı hesabı tek transaction içinde eklenir (sp_GozetmenEkle)
            Dene(() => _db.Calistir("EXEC dbo.sp_GozetmenEkle @PersonelNo, @AdSoyad, @Unvan, @BolumId, @Aktif, @Sifre",
                ("@PersonelNo", personelNo), ("@AdSoyad", adSoyad), ("@Unvan", unvan),
                ("@BolumId", bolumId), ("@Aktif", aktif), ("@Sifre", sifre)),
                "Gözetmen eklendi. Kullanıcı adı, küçük harfle personel numarasıdır.");
        }
        else
        {
            Dene(() => _db.Calistir(@"
                UPDATE dbo.Gozetmen
                SET PersonelNo = @PersonelNo, AdSoyad = @AdSoyad, Unvan = @Unvan, BolumId = @BolumId, Aktif = @Aktif
                WHERE GozetmenId = @GozetmenId",
                ("@GozetmenId", gozetmenId), ("@PersonelNo", personelNo), ("@AdSoyad", adSoyad),
                ("@Unvan", unvan), ("@BolumId", bolumId), ("@Aktif", aktif)), "Gözetmen kaydedildi.");
        }
        return RedirectToAction("Index");
    }

    [HttpPost]
    public IActionResult Sil(int gozetmenId)
    {
        Dene(() => _db.Calistir("EXEC dbo.sp_GozetmenSil @GozetmenId", ("@GozetmenId", gozetmenId)), "Gözetmen silindi.");
        return RedirectToAction("Index");
    }
}
