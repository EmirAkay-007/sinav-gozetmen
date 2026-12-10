// SQL Server ile konuşan tek sınıf. İş kuralı içermez: sorguyu gönderir, sonucu döndürür.
using System.Data;
using Microsoft.Data.SqlClient;

namespace SinavGozetmen.Data;

public class Db
{
    private readonly string _baglantiCumlesi;

    public Db(IConfiguration ayarlar)
    {
        // Bağlantı cümlesi appsettings.json dosyasından gelir
        _baglantiCumlesi = ayarlar.GetConnectionString("SinavDb")
            ?? throw new InvalidOperationException("appsettings.json içinde SinavDb bağlantı cümlesi yok.");
    }

    // Satır döndüren sorgular (SELECT veya SELECT yapan SP) için
    public DataTable Tablo(string sql, params (string Ad, object? Deger)[] parametreler)
    {
        using var baglanti = new SqlConnection(_baglantiCumlesi);
        using var komut = KomutHazirla(sql, baglanti, parametreler);
        using var adaptor = new SqlDataAdapter(komut);
        var tablo = new DataTable();
        adaptor.Fill(tablo);   // bağlantıyı kendisi açar ve kapatır
        return tablo;
    }

    // Satır döndürmeyen işlemler (INSERT, UPDATE, DELETE, işlem SP'leri) için
    public void Calistir(string sql, params (string Ad, object? Deger)[] parametreler)
    {
        using var baglanti = new SqlConnection(_baglantiCumlesi);
        using var komut = KomutHazirla(sql, baglanti, parametreler);
        baglanti.Open();
        komut.ExecuteNonQuery();
    }

    // Değerler sorgu metnine yapıştırılmaz, parametre olarak gider (SQL injection önlemi)
    private static SqlCommand KomutHazirla(string sql, SqlConnection baglanti, (string Ad, object? Deger)[] parametreler)
    {
        var komut = new SqlCommand(sql, baglanti);
        foreach (var (ad, deger) in parametreler)
            komut.Parameters.AddWithValue(ad, deger ?? DBNull.Value);
        return komut;
    }

    // Veritabanından gelen hatayı ekranda gösterilecek metne çevirir
    public static string HataMesaji(SqlException hata)
    {
        // 50000 ve üstü: trigger ve SP'lerde THROW ile bizim yazdığımız mesajlar (K6, K7, K9...)
        if (hata.Number >= 50000) return hata.Errors[0].Message;

        return hata.Number switch
        {
            515 => "Zorunlu bir alan boş bırakıldı.",
            2601 or 2627 => "Aynı bilgilerle bir kayıt zaten var.",
            547 when hata.Message.Contains("CHECK") => "Girilen değer izin verilen aralıkta değil.",
            547 => "Bu kayıt başka kayıtlarda kullanıldığı için işlem yapılamaz.",
            _ => "Veritabanı hatası: " + hata.Errors[0].Message
        };
    }
}
