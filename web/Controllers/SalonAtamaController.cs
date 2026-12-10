// Ekran 4: Seçilen sınava uygun salonları listeleme, atama ve kaldırma
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Koordinator")]
public class SalonAtamaController : TemelController
{
    public SalonAtamaController(Db db) : base(db) { }

    public IActionResult Index(int? sinavId)
    {
        SinavBilgisiYukle(sinavId);
        if (sinavId != null)
        {
            ViewBag.Atananlar = _db.Tablo(@"
                SELECT l.SalonId, l.Bina, l.SalonAdi, l.Kapasite
                FROM dbo.SinavSalon AS ss
                JOIN dbo.Salon AS l ON l.SalonId = ss.SalonId
                WHERE ss.SinavId = @SinavId
                ORDER BY l.Bina, l.SalonAdi", ("@SinavId", sinavId));

            // Boş salonları veritabanı hesaplar
            ViewBag.Uygunlar = _db.Tablo("SELECT * FROM dbo.fn_UygunSalonlar(@SinavId) ORDER BY Bina, SalonAdi", ("@SinavId", sinavId));
        }
        return View();
    }

    [HttpPost]
    public IActionResult Ata(int sinavId, int salonId)
    {
        Dene(() => _db.Calistir("EXEC dbo.sp_SalonAta @SinavId, @SalonId", ("@SinavId", sinavId), ("@SalonId", salonId)), "Salon atandı.");
        return RedirectToAction("Index", new { sinavId });
    }

    [HttpPost]
    public IActionResult Kaldir(int sinavId, int salonId)
    {
        Dene(() => _db.Calistir("DELETE FROM dbo.SinavSalon WHERE SinavId = @SinavId AND SalonId = @SalonId",
            ("@SinavId", sinavId), ("@SalonId", salonId)), "Salon ataması kaldırıldı.");
        return RedirectToAction("Index", new { sinavId });
    }
}
