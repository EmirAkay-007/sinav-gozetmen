// Ekran 3: Sınav oluşturma, listeleme, kesinleştirme ve iptal
using System.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Koordinator")]
public class SinavController : TemelController
{
    public SinavController(Db db) : base(db) { }

    public IActionResult Index()
    {
        ViewBag.Donemler = _db.Tablo("SELECT DonemId, AkademikYil, Donem FROM dbo.AkademikDonem ORDER BY BaslangicTarihi DESC");
        ViewBag.Dersler = _db.Tablo("SELECT DersId, DersKodu, DersAdi, Sube FROM dbo.Ders ORDER BY DersKodu, Sube");
        return View(_db.Tablo("SELECT * FROM dbo.vw_SinavDetay ORDER BY Tarih, BaslangicSaati"));
    }

    [HttpPost]
    public IActionResult Olustur(int? donemId, int? dersId, string? sinavTuru, DateTime? tarih, TimeSpan? baslangicSaati, int? sureDakika, int? ogrenciSayisi)
    {
        string? uyari = null;

        bool oldu = Dene(() =>
        {
            // SP sınavı ekler, K8 trigger'ı sorumluyu atar ya da Uyari tablosuna yazar.
            // Uyarı yazıldıysa aynı sorguda geri okuyup ekranda gösteriyoruz.
            DataTable sonuc = _db.Tablo(@"
                DECLARE @YeniId int;
                EXEC dbo.sp_SinavOlustur @DonemId, @DersId, @SinavTuru, @Tarih, @BaslangicSaati, @SureDakika, @OgrenciSayisi, @YeniId OUTPUT;
                SELECT Mesaj FROM dbo.Uyari WHERE SinavId = @YeniId;",
                ("@DonemId", donemId), ("@DersId", dersId), ("@SinavTuru", sinavTuru), ("@Tarih", tarih),
                ("@BaslangicSaati", baslangicSaati), ("@SureDakika", sureDakika), ("@OgrenciSayisi", ogrenciSayisi));

            if (sonuc.Rows.Count > 0) uyari = (string)sonuc.Rows[0]["Mesaj"];
        }, "Sınav Taslak olarak oluşturuldu.");

        if (oldu)
        {
            if (uyari != null) TempData["Uyari"] = uyari;
            else TempData["Basari"] = "Sınav Taslak olarak oluşturuldu, dersin sorumlusu gözetmen olarak atandı (K8).";
        }
        return RedirectToAction("Index");
    }

    [HttpPost]
    public IActionResult Kesinlestir(int sinavId)
    {
        Dene(() => _db.Calistir("EXEC dbo.sp_SinavKesinlestir @SinavId", ("@SinavId", sinavId)), "Sınav kesinleştirildi.");
        return RedirectToAction("Index");
    }

    [HttpPost]
    public IActionResult Iptal(int sinavId)
    {
        // Atamaların kaldırılması ve log burada değil, trg_Sinav_Iptal içinde (K10)
        Dene(() => _db.Calistir("EXEC dbo.sp_SinavIptal @SinavId", ("@SinavId", sinavId)),
            "Sınav iptal edildi, salon ve gözetmen atamaları kaldırıldı (K10).");
        return RedirectToAction("Index");
    }
}
