// Veritabanından gelen tarih ve saatleri ekrana uygun yazıya çevirir
namespace SinavGozetmen.Data;

public static class Bicim
{
    public static string Tarih(object deger) => ((DateTime)deger).ToString("dd.MM.yyyy");

    public static string Saat(object deger) => ((TimeSpan)deger).ToString(@"hh\:mm");

    // <input type="date"> kutusu değeri bu biçimde ister
    public static string TarihKutusu(object? deger) => deger is DateTime t ? t.ToString("yyyy-MM-dd") : "";

    // Rapor tablolarında hücreyi türüne göre yazar: tarih, tarih ve saat, saat, boş değer
    public static string Hucre(object deger) => deger switch
    {
        DBNull => "-",
        DateTime t when t.TimeOfDay == TimeSpan.Zero => t.ToString("dd.MM.yyyy"),
        DateTime t => t.ToString("dd.MM.yyyy HH:mm:ss"),
        TimeSpan saat => saat.ToString(@"hh\:mm"),
        _ => deger.ToString() ?? ""
    };
}
