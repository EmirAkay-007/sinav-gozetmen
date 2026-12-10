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
