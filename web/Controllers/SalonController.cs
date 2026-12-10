// Ekran 2 (Tanımlar): Salon ekleme, güncelleme, silme ve listeleme
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Koordinator")]
public class SalonController : TemelController
{
    public SalonController(Db db) : base(db) { }

    // id verilirse o salon formda düzenlenmek üzere açılır
    public IActionResult Index(int? id)
    {
        if (id != null)
        {
            var secilen = _db.Tablo("SELECT * FROM dbo.Salon WHERE SalonId = @Id", ("@Id", id));
            if (secilen.Rows.Count == 1) ViewBag.Duzenlenen = secilen.Rows[0];
        }
        return View(_db.Tablo("SELECT * FROM dbo.Salon ORDER BY Bina, SalonAdi"));
    }

    // salonId = 0 ise yeni kayıt, değilse güncelleme
    [HttpPost]
    public IActionResult Kaydet(int salonId, string? salonAdi, string? bina, short kat, int kapasite, bool aktif)
    {
        string sql = salonId == 0
            ? "INSERT INTO dbo.Salon (SalonAdi, Bina, Kat, Kapasite, Aktif) VALUES (@SalonAdi, @Bina, @Kat, @Kapasite, @Aktif)"
            : "UPDATE dbo.Salon SET SalonAdi = @SalonAdi, Bina = @Bina, Kat = @Kat, Kapasite = @Kapasite, Aktif = @Aktif WHERE SalonId = @SalonId";

        Dene(() => _db.Calistir(sql,
            ("@SalonId", salonId), ("@SalonAdi", salonAdi), ("@Bina", bina),
            ("@Kat", kat), ("@Kapasite", kapasite), ("@Aktif", aktif)), "Salon kaydedildi.");
        return RedirectToAction("Index");
    }

    [HttpPost]
    public IActionResult Sil(int salonId)
    {
        // Sınavda kullanılan salonu FOREIGN KEY korur; veritabanı silmeyi reddeder
        Dene(() => _db.Calistir("DELETE FROM dbo.Salon WHERE SalonId = @SalonId", ("@SalonId", salonId)), "Salon silindi.");
        return RedirectToAction("Index");
    }
}
