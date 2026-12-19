# Doğrulama

[English](VALIDATION.md) · [Türkçe](VALIDATION.tr.md)

## 0.1.2 sürümü

Kapatılan doğrudan TC sorgusu, tek açık rapor tarih sorgusu ve yerel tam TC filtresiyle değiştirildi. Kaynağa gömülü ABAP Unit regresyon testleri tarih sorgusu yanıtının ayrıştırılmasını, aynı maskeli biçime sahip farklı TC numarası karşısında tam eşleşmeyi, eşleşme bulunamamasını, 100 ham kayıt uyarısı ve 99 kayıtta sıfırlanmasını, filtrenin verilmemesi ile boş verilmesi arasındaki farkı, giriş öncesi geçersiz tarih ve TC denetimini, yalnız tarih içeren sorgu gövdesini, kota hatalarında tekrar sorgu yapılmamasını ve süzülmüş raporlardan ID seçilmesini kapsıyor.

Yerel statik kontrollerde abaplint v700 ve `tools/chk700.py` 0 bulgu verdi, 72 sütunu aşan ABAP kaynak satırı bulunmadı. İstemci, SOAP, yardımcı işlevler, Liste ve Onay sınıflarının taklit backend ile izole open-abap transpiler çalıştırmasında seçilen 48 testin tamamı geçti.

### SAP ortamında doğrulama

A4H/001’de (SAP_BASIS 816) değişen include ve iki rapor birlikte etkinleştirildi. Beş etkin ABAP kaynağı `13453017626fe6445c72c7c2442cb6711bf8476a` commit’i ile karşılaştırıldı ve satır sonlarıyla sondaki boşluklar normalize edildikten sonra eşleşti. Sürüm hazırlığında yalnız sürüm etiketleri ve kullanılmayan sürüm sabiti güncellendi, test edilen iş mantığı korundu.

| Rapor | Geçen ABAP Unit testleri |
|---|---:|
| `ZCHE_VIZITE_SETUP` | 48/48 |
| `ZCHE_VIZITE` | 42/42 |
| `ZCHE_VIZITE_HR` | 47/47 |
| `ZCHE_VIZITE_ONAY` | 48/48 |
| Toplam çalıştırma | 185/185 |

38 ortak test bir kez sayıldığında toplam 71 tekil test geçti. A4H sözdizimi kontrolü mevcut POSIX regex uyarılarını ve regresyon testinde kasıtlı olarak geçersiz kullanılan tarih sabitine ilişkin uyarıyı verdi, hata bulunmadı. Bu değişiklik için gerçek SGK hesabıyla ya da SAP HR yazımıyla test yapılmadı. Aşağıdaki önceki A4H sonuçları ve ekran görüntüleri tarihsel kanıtlardır.

## Önceki sürüm (0.1.1)

Test kapsamı, işyeri adı güncellemesi (0.1.1). A4H/001’de (SAP_BASIS 816) beş nesne incelendi ve dört yürütülebilir raporun birim testleri çalıştırıldı.

| Konu | Sonuç |
|---|---|
| ABAP Unit | 68 tekil test geçti. ADT, Kurulum için 45, Liste için 40, HR ve Onay için 44’er test metodu çalıştırdı. Her çalıştırma 35 ortak testi içerir. |
| A4H aktivasyonu | Beş nesne aktif. Önceki aktivasyonda 7.00 uyumu için korunan POSIX regex uyarısı kaydedildi. |
| Statik kontroller | abaplint v700 ve `tools/chk700.py` 0 bulgu. Kaynakta 72 sütun sınırı. |
| SM59 | A4H’de `RFC_MODIFY_HTTP_DEST_TO_EXT` için `I`/`M` eylemleri ve `RFC_READ_HTTP_DESTINATION` için SSL/port çıktıları incelendi. Kurulum raporu, uydurma bilgilerle iki G tipi hedefi ve TVARVC ayarlarını kaydetti. |
| A4H’de SAP HR | `T554S` bulunamadı. `PA2001` yazımı ve `PA0770`/`T554T`/`PA0001` alanları bir HR sisteminde doğrulanmayı bekliyor. |
| Uydurma bilgilerle SGK girişi | HTTPS isteği SGK’ya ulaştı. SGK 105 (geçersiz giriş) döndürdü. Rapor Türkçe hata gösterdi ve tekrar denemediğini bildirdi. |
| Gerçek Vizite hesabı | Canlı giriş, listeleme, kapatma, bildirim ve iptal denenmedi. |
| SGK yanıt biçimi | İstek ve yanıt yapısı SGK WSDL’ine (`ViziteGonder.wsdl`) uyar, boş (nil) dizi öğeleri dahil. Tarih biçimi ve saat dilimi canlı veriyle doğrulanmadı. Ayrıştırıcı birden çok biçimi destekler. |
| `onaylIptal` | SGK kılavuzu yalnız `medulaRaporId` der, WSDL `bildirimId` alanını da tanımlar. İstek ikisini de gönderir, canlı sonuç doğrulanmadı. |
| SAP_BASIS 7.00 çalışma zamanı | Sözdizimi statik olarak denetlendi. Gerçek 7.00 sisteminde çalıştırma yapılmadı. |

İki bağımsız kod incelemesinde kapanan bulguların kayıtları `b82e1e4`, `738e5cc` ve `f69d7a9`.

## Ekran kanıtı

| Görsel | Gözlem |
|---|---|
| [S01](docs/img/S01-se38.png) | SE38’de beş nesne de etkin ve $TMP paketinde. Görsel ilgili ekran kesitlerini bir araya getirir. |
| [S02](docs/img/S02-kurulum.png) | Türkçe kurulum alanları. A4H iki TC adayını da “bu sistemde yok” olarak gösterdi. |
| [S02 F4](docs/img/S02-f4.png) | Devamsızlık türüne F4 uygulandığında durum çubuğunda `T554T ?` görüldü. |
| [S03](docs/img/S03-goster.png) | Etkin ayarlarda `KURULUM` ve `VARSAYILAN` göründü. Uydurma kullanıcı adı maskeli, HR denetimi olumsuz. |
| [S04 Kaydet](docs/img/S04-kaydet.png) · [SM59](docs/img/S04-sm59.png) | Kurulum çıktısı iki hedefin ve TVARVC’nin kaydedildiğini gösteriyor. SM59’da yalnız projeye ait iki hedef görünüyor. |
| [S05](docs/img/S05-giris.png) | SGK, uydurma giriş bilgilerini 105 koduyla reddetti. |
| [S06 Liste](docs/img/S06-liste.png) · [HR](docs/img/S06-hr.png) · [Onay](docs/img/S06-onay.png) | Önceki sürümün üç seçim ekranı. Liste ve Onay’da etiketler ve kesim tarihi davranışı değişti. HR ve Onay’da test seçili. Bildirim durumu boş başlayıp iki seçenek sunuyor. |
| [S07](docs/img/S07-abap-unit.png) | Dört ABAP Unit çalıştırmasının SE38 durum satırları bir arada. |

Program alanları ve sonuç metinleri Türkçedir. Standart SAP GUI denetimleri oturum dilini izler. Bu A4H görüntülerindeki program başlıkları ilk kurulumdan kalan İngilizce başlıklardır; repodaki başlıklar Türkçedir.

[Kurulum rehberine dön](WALKTHROUGH.tr.md)
