// Bütün controller'ların ortak atası: veritabanı nesnesi ve hata gösterme burada.
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

public abstract class TemelController : Controller
{
    protected readonly Db _db;

    protected TemelController(Db db)
    {
        _db = db;
    }

    // Salon ve gözetmen atama ekranlarının ortak üst kısmı: sınav listesi ve seçilen sınav
    protected void SinavBilgisiYukle(int? sinavId)
    {
        ViewBag.Sinavlar = _db.Tablo("SELECT * FROM dbo.vw_SinavDetay WHERE Durum <> N'İptal' ORDER BY Tarih, BaslangicSaati");
        if (sinavId != null)
        {
            var secilen = _db.Tablo("SELECT * FROM dbo.vw_SinavDetay WHERE SinavId = @SinavId", ("@SinavId", sinavId));
            if (secilen.Rows.Count == 1) ViewBag.Sinav = secilen.Rows[0];
        }
    }

    // İşlemi dener. Veritabanı reddederse mesajı sayfanın üstünde gösterir.
    // TempData: yönlendirmeden sonraki ilk sayfada okunup silinen geçici bilgi.
    protected bool Dene(Action islem, string basariMesaji)
    {
        try
        {
            islem();
            TempData["Basari"] = basariMesaji;
            return true;
        }
        catch (SqlException hata)
        {
            TempData["Hata"] = Db.HataMesaji(hata);
            return false;
        }
    }
}
