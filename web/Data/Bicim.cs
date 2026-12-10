// Veritabanından gelen tarih ve saatleri ekrana uygun yazıya çevirir
namespace SinavGozetmen.Data;

public static class Bicim
{
    public static string Tarih(object deger) => ((DateTime)deger).ToString("dd.MM.yyyy");

    public static string Saat(object deger) => ((TimeSpan)deger).ToString(@"hh\:mm");

    // <input type="date"> kutusu değeri bu biçimde ister
    public static string TarihKutusu(object? deger) => deger is DateTime t ? t.ToString("yyyy-MM-dd") : "";
}
