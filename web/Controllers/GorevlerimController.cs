// Ekran 6: Gözetmen yalnızca kendi görevlerini görür
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

[Authorize(Roles = "Gozetmen")]
public class GorevlerimController : TemelController
{
    public GorevlerimController(Db db) : base(db) { }

    // Kimlik adres çubuğundan değil çerezden okunur; başkasının görevi istenemez
    private int GozetmenId => int.Parse(User.FindFirst("GozetmenId")!.Value);

    public IActionResult Index()
    {
        var gorevler = _db.Tablo("EXEC dbo.sp_GorevCizelgesi @Baslangic, @Bitis, @GozetmenId",
            ("@Baslangic", new DateTime(2000, 1, 1)), ("@Bitis", new DateTime(2100, 1, 1)), ("@GozetmenId", GozetmenId));
        return View(gorevler);
    }
}
