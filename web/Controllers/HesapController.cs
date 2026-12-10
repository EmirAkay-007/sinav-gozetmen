// Ekran 1: Giriş ve çıkış
using System.Data;
using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

namespace SinavGozetmen.Controllers;

public class HesapController : TemelController
{
    public HesapController(Db db) : base(db) { }

    [AllowAnonymous]
    [HttpGet]
    public IActionResult Giris()
    {
        if (User.Identity?.IsAuthenticated == true) return RoleGoreYonlendir(User.IsInRole("Koordinator"));
        return View();
    }

    [AllowAnonymous]
    [HttpPost]
    public async Task<IActionResult> Giris(string? kullaniciAdi, string? sifre)
    {
        // Şifre karşılaştırması veritabanında yapılır (sp_GirisYap), buraya hash gelmez
        DataTable sonuc = _db.Tablo("EXEC dbo.sp_GirisYap @KullaniciAdi, @Sifre",
            ("@KullaniciAdi", kullaniciAdi ?? ""), ("@Sifre", sifre ?? ""));

        if (sonuc.Rows.Count == 0)
        {
            ViewBag.Hata = "Kullanıcı adı veya şifre yanlış.";
            return View();
        }

        DataRow k = sonuc.Rows[0];
        bool koordinator = (string)k["Rol"] == "Koordinator";

        // Çereze yazılacak bilgiler. Rol, [Authorize(Roles = ...)] denetiminde kullanılır.
        var bilgiler = new List<Claim>
        {
            new(ClaimTypes.Name, koordinator ? "Sınav Koordinatörü" : (string)k["AdSoyad"]),
            new(ClaimTypes.Role, (string)k["Rol"])
        };
        if (!koordinator) bilgiler.Add(new Claim("GozetmenId", k["GozetmenId"].ToString()!));

        var kimlik = new ClaimsIdentity(bilgiler, CookieAuthenticationDefaults.AuthenticationScheme);
        await HttpContext.SignInAsync(new ClaimsPrincipal(kimlik));
        return RoleGoreYonlendir(koordinator);
    }

    [HttpPost]
    public async Task<IActionResult> Cikis()
    {
        await HttpContext.SignOutAsync();
        return RedirectToAction("Giris");
    }

    public IActionResult Yetkisiz() => View();

    private IActionResult RoleGoreYonlendir(bool koordinator) =>
        koordinator ? RedirectToAction("Index", "Salon") : RedirectToAction("Index", "Gorevlerim");
}
