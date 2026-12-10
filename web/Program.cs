// Uygulamanın başlangıç noktası: servisler burada tanıtılır, istekler buradan geçer.
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Mvc;
using SinavGozetmen.Data;

var builder = WebApplication.CreateBuilder(args);

// MVC. Filtre: veri değiştiren her form (POST) sahte istek koruması anahtarını taşımalı.
builder.Services.AddControllersWithViews(o => o.Filters.Add(new AutoValidateAntiforgeryTokenAttribute()));

// Veritabanı sınıfı: controller'lar bunu kurucularında isteyince otomatik verilir.
builder.Services.AddSingleton<Db>();

// Giriş bilgisi şifreli bir çerezde tutulur.
builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(o =>
    {
        o.LoginPath = "/Hesap/Giris";          // giriş yapmamış kişi buraya gönderilir
        o.AccessDeniedPath = "/Hesap/Yetkisiz"; // rolü yetmeyen kişi buraya gönderilir
    });
builder.Services.AddAuthorization();

var app = builder.Build();

app.UseStaticFiles();     // wwwroot içindeki site.css
app.UseRouting();
app.UseAuthentication();  // kim olduğunu çerezden okur
app.UseAuthorization();   // o ekrana girip giremeyeceğine bakar

// Kök adres (/) giriş ekranını açar.
app.MapControllerRoute("giris", "", new { controller = "Hesap", action = "Giris" })
   .RequireAuthorization();

// Diğer adresler: /Controller/Action/id. Action yazılmazsa Index kabul edilir (/Salon = /Salon/Index).
app.MapControllerRoute("varsayilan", "{controller}/{action=Index}/{id?}")
   .RequireAuthorization();

app.Run();
