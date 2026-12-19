# SGK Vizite kurulum ve kullanım rehberi

[English](WALKTHROUGH.md) · [Türkçe](WALKTHROUGH.tr.md) · [Ana sayfa](README.tr.md)

![SAP, SM59 üzerinden SGK Vizite’ye SOAP ve HTTPS ile bağlanır](docs/img/vizite-flow.png)

SAP, SM59 üzerinden Vizite’ye SOAP istekleri gönderir. Dönen raporları listeleyebilir veya SAP HR’de devamsızlık hazırlayabilirsiniz. İşveren bildirimi SGK’ya ayrı bir işlemle gider.

<a name="kurulum"></a>

## 1. SGK giriş bilgilerini edinin

Bu bölüm, SGK tarafında hiçbir şey bilmeyen biri için yazıldı. Program SGK'ya kendi başına bir hesapla bağlanmaz. İşyerinin Vizite'de rapor onaylarken kullandığı bilgilerle bağlanır.

### Hangi bilgiler gerekiyor

[SGK'nın web servis kılavuzuna](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf) göre giriş metodu (`wsLogin`) üç bilgi ister. Bunlar Vizite web ekranındaki bilgilerle aynıdır.

| Bilgi | SGK'daki adı | Biçim | Kurulum ekranındaki alan |
|---|---|---|---|
| Kullanıcı kodu | Kullanıcı Kodu (kullanıcı adı) | En çok 11 karakter | **Vizite kullanıcısı** |
| İşyeri kodu | İşyeri Kodu | En çok 4 rakam. Ana işverende genelde `0`, alt işverende alt işveren numarası | **SGK işyeri kodu** |
| İşyeri şifresi | İşyeri Şifresi | En çok 36 karakter | **Şifre (boşsa korunur)** |

Karıştırılan üç şey:

- **İşyeri kodu, işyeri sicil numarası değildir.** Uzun sicil numarasını girmeyin.
- **e-Devlet şifresi ve e-SGK şifresi işe yaramaz.** Gereken, işyerinin e-Bildirge (SGK işveren sistemi) bilgileridir.
- **e-Bildirge'deki "sistem şifresi" istenmez.** Web servis yalnız **işyeri şifresini** alır. İki şifre ayrıdır.

### Bilgileri kimden alırsınız

Sırayla deneyin:

1. **Şirket içinde sorun.** Bugün Vizite'de raporları onaylayan kişi bu bilgileri zaten kullanıyor. Genelde İK, bordro birimi ya da mali müşavirdedir.
2. **e-Devlet.** Bilgiyi kimse bilmiyorsa işveren ya da yetkili işveren vekili, e-Devlet'teki SGK işveren şifre hizmetinden (e-SGK Şifre) işyerinin kullanıcı kodunu ve işyeri şifresini görüntüleyebilir.
3. **SGK'ya başvuru.** e-Devlet'te görünmüyorsa ya da yeni şifre gerekiyorsa işyerinin bağlı olduğu SGK il müdürlüğüne veya sosyal güvenlik merkezine işveren şifresi başvurusu yapılır. İşlemi vekil yapacaksa noter onaylı vekaletname istenebilir.

Aynı şirketin birden çok SGK işyeri dosyası varsa her dosyanın kendi kullanıcı kodu ve şifresi olur. Kurulum ekranında her dosyayı ayrı işyeri olarak girin ve her birine kendi **işyeri adını** verin, örneğin `IST` ve `ANK`. Ad yalnız SAP içinde işyerini ayırır. SGK işyeri kodu ayrı alana girilir, bu yüzden iki dosyanın kodu da `0` olabilir.

Bilgileri e-posta veya mesajla dolaştırmayın. Kurulum ekranına doğrudan, yetkili kişi girsin.

### Bilgileri önce SGK'nın kendi ekranında deneyin

1. [SGK Vizite giriş ekranını](https://uyg.sgk.gov.tr/vizite/welcome.do) açın ve işveren girişini seçin.
2. Kullanıcı kodu, işyeri kodu ve işyeri şifresini girin. Ekran ek bilgi ya da SGK'ya kayıtlı telefona gelen bir doğrulama kodu isteyebilir.
3. Raporlar ekranı açılıyorsa bilgiler doğrudur. SAP kurulumuna geçin.

Web servis girişinin SMS doğrulaması isteyip istemediği gerçek bir hesapla denenmedi. Kılavuzdaki `wsLogin` yalnız yukarıdaki üç bilgiyi alır.

### SAP'de giriş testini yapın

[4. bölümdeki](#4-kurulum-raporuyla-ayarları-yapın) kurulum ekranında bilgileri kaydedin ve **SGK girişini dene** düğmesine basın. Bu düğme yalnız giriş yapar; rapor okumaz, bildirim göndermez.

| Sonuç | Anlamı | Ne yapılır |
|---|---|---|
| `0` | Giriş başarılı | Kurulum hazır. |
| `105` | SGK kullanıcıyı, işyeri kodunu ya da şifreyi kabul etmedi | Program tekrar denemez. Bilgileri web ekranında yeniden deneyin. Web'de çalışıp burada çalışmıyorsa işyerinin SGK müdürlüğüne Vizite web servis erişimini sorun. Yanlış bilgiyle arka arkaya denemeyin. |
| `NO_TRUST` | SAP, SGK sertifikasına güvenmiyor | [3. bölüm](#3-strust-ile-sgk-sertifikasına-güvenin) adımını Basis yöneticisine yaptırın. |
| SSL ya da port uyarısı | SM59 kaydı SSL'siz veya 443 dışında | `ZCHE_VIZITE` kaydını [elle kurulum](#elle-sm59-kurulumu) tablosuna göre düzeltin. Program şifreyi bu durumda göndermez. |
| `SGK HTTP …` ya da bağlantı hatası | SAP sunucusu SGK'ya ulaşamıyor | Basis yöneticisi, sunucunun `uyg.sgk.gov.tr:443` adresine çıkabildiğini (güvenlik duvarı, proxy) kontrol etsin. |

### Bağlantı nasıl çalışır

Her çalıştırmada aşağıdakiler olur:

1. Rapor, işyerinin kasa kaydından (`ZCHE_VIZITE_KEY_<işyeri adı>`) kullanıcı kodunu, işyeri kodunu ve şifreyi okur. Rapor ekranlarında **İşyeri adı (kurulumdaki)** işyerini kurulumdaki adıyla seçer, **İşyeri kodu (boşsa kasadan)** SGK kodunu yalnız o çalıştırma için değiştirir. Bunun için kullanıcının o kayda `S_ICF` yetkisi olmalıdır ([9. bölüm](#9-yetkileri-ayırın)).
2. SGK bağlantısının (`ZCHE_VIZITE`) adresi `uyg.sgk.gov.tr`, SSL'i açık ve portu 443 değilse şifre gönderilmez.
3. `wsLogin` ile giriş yapılır. SGK 30 dakika geçerli bir anahtar (token) verir. Program bu anahtarı 25 dakika kullanır, sonra yeniden giriş yapar.
4. Rapor sorguları, okundu kapatma ve bildirimler bu anahtarla gider. Anahtar süresi dolarsa (`106`) program bir kez yeniden giriş yapar. Şifre hatasında (`105`) durur.
5. Açık rapor sorgusunda poliklinik tarihi kesim tarihinden önce olan ilk 100 kayıt döner. SGK, işveren başına son 24 saatte en çok iki tarih sorgusuna izin verir ve sorgular arasında asgari süre uygular. Test çalıştırmaları dahil sorgu kotasını raporlar arasında birlikte planlayın ([6. bölüm](#raporlar)).

## 2. Yalnız gereken programları kurun

SE38’de listedeki sırayla nesne oluşturun, ilgili kaynağı kopyalayıp yapıştırın ve etkinleştirin. Paket ve taşıma isteğini sisteminizin geliştirme sürecine göre seçin.

| Nesne | Tür | Başlık | Kullanım |
|---|---|---|---|
| [`ZCHE_VIZITE_CORE`](src/zche_vizite_core.prog.abap) | Include program | SGK Vizite: ortak çekirdek | Her zaman. SOAP, oturum, ayarlar ve maskeleme. |
| [`ZCHE_VIZITE_SETUP`](src/zche_vizite_setup.prog.abap) | Yürütülebilir rapor | SGK Vizite: kurulum ve ayarlar | Her zaman. Ayarlar, SM59 ve giriş testi. |
| [`ZCHE_VIZITE`](src/zche_vizite.prog.abap) | Yürütülebilir rapor | SGK Vizite: rapor listesi | Listeleme ve isteğe bağlı okundu kapatma. |
| [`ZCHE_VIZITE_HR`](src/zche_vizite_hr.prog.abap) | Yürütülebilir rapor | SGK Vizite: raporları PA2001'e yaz | SAP HR ve PA2001 devamsızlık yazımı. |
| [`ZCHE_VIZITE_ONAY`](src/zche_vizite_onay.prog.abap) | Yürütülebilir rapor | SGK Vizite: çalışmazlık bildirimi | Bildirim, personelim değildir ve iptal. |

ADT’de include için “used in multiple master programs” hatası çıkarsa include’u bir raporla birlikte etkinleştirin. SE38’de raporu seçip **Program → Yürüt → Birim testleri** ile testleri açın. Önceki 0.1.1 kaynağı için A4H’de dört raporda ortak testler bir kez sayıldığında 68 test geçti. Mevcut kurulumu güncellerken include, Liste ve Onay raporlarını birlikte güncelleyin, etkinleştirin ve kullanmadan önce hedef SAP sisteminde testleri çalıştırın. [Doğrulama](VALIDATION.tr.md)

## 3. STRUST ile SGK sertifikasına güvenin

Basis yöneticisi, `uyg.sgk.gov.tr` sertifika zincirini doğrulayıp güvenilen kök sertifikayı STRUST’ta **SSL istemci Anonim** PSE’sine ekler. Kurulum raporu sertifika yüklemez. Güven zinciri hatası bağlantı testinde `NO_TRUST` olarak tanınır.

## 4. Kurulum raporuyla ayarları yapın

SA38’de `ZCHE_VIZITE_SETUP` çalıştırın.

| Blok | Ne girilir |
|---|---|
| **TC numarası nerede** | `PA0770-MERNI`, `PA0002-PERID` veya başka tablo ve alan. Sistem adaylar için dolu ve geçerli TC sayılarını gösterir. |
| **Vaka başına devamsızlık türü** | Dört vaka için HR alt türlerini seçin. F4, `T554T` üzerinden değerleri arar. |
| **İşyeri (SGK) ve personel alanları** | **İşyeri adı**: işyerine verdiğiniz kısa ad (A-Z, 0-9, `_`, en çok 10 karakter, ör. `IST`). **SGK işyeri kodu**: [1. bölümdeki](#1-sgk-giriş-bilgilerini-edinin) kod; boş bırakılırsa kayıtlı kod korunur, yeni işyerinde ad rakamsa kod olarak alınır. Ardından Vizite kullanıcısı, şifre ve personel alanı + alt alanı deseni (ör. `1000*`). |
| **Varsayılanlar** | Yazılan raporu kapatma, devamsızlık bitişi, çakışma kuralı, bildirim sınırı (1–50), tam TC izni ve SGK bağlantı hedefi. Tam TC iznini kapalı tutun. |

![A4H kurulum alanları](docs/img/S02-kurulum.png)

HR kurulu sistemde F4 tanımlı devamsızlık türlerini listeler. A4H’de HR olmadığından F4 yalnız `T554T` tablosunun bulunmadığını bildirir. [A4H’de F4](docs/img/S02-f4.png)

1. **Ayarları, denetimleri göster** ile etkin değerleri, kaynaklarını, işyerlerini ve denetimleri okuyun. Şifre korunur ve kullanıcı kodu maskelenir.
2. **Kaydet (TVARVC ve SM59)** ile ayarları kaydedin. Eksik SGK hedefi oluşturulur. Doğru SGK hedefi zaten varsa ayarları korunur. İşyeri kaydı kendi kasa hedefi başarıyla kaydedildiğinde yazılır. TVARVC için STVARV değiştirme, hedef oluşturmak için `S_RFC_ADM` yetkisi gerekir.
3. **SGK girişini dene** yalnız `wsLogin` çağırır. İş göremezlik raporu okuma veya bildirim yazma işlemi yapmaz. Önce gerçek yetkili hesabın doğrulamasını tamamlayın.

![Etkin ayarlarda KURULUM, VARSAYILAN ve HR denetimi](docs/img/S03-goster.png)

A4H’de kurulum raporu, uydurma erişim bilgileriyle iki hedefi ve TVARVC ayarlarını kaydetti. SGK giriş kontrolü bu bilgilerle 105 kodu döndürdü. [Kaydetme sonucu](docs/img/S04-kaydet.png) · [SM59 listesi](docs/img/S04-sm59.png) · [Giriş sonucu](docs/img/S05-giris.png)

### Elle SM59 kurulumu

| Tip G hedefi | Teknik ayar |
|---|---|
| `ZCHE_VIZITE` | `uyg.sgk.gov.tr` · `443` · SSL etkin, Anonim PSE · `/Ws_Vizite/services/ViziteGonder` |
| `ZCHE_VIZITE_KEY_<ad>` | `vizite-key.invalid` · yol öneki `/<kullanıcı>/<SGK işyeri kodu>/<şifre>` |

SGK hedefini ve kasa hedefini ayrı tutun. Kasa hedefi yalnız yapılandırma okumak içindir. **Connection Test** işlemini servis hedefinde kullanın. Elle kurulumdan sonra TVARVC işyeri eşlemelerini doğrulayın.

## 5. Ayarların önceliği

Çalıştırma ekranı (ve yüklenen varyant) → TVARVC kurulumu → yerleşik varsayılan. **Göster** çıktısı `KURULUM` veya `VARSAYILAN` yazar. TVARVC istemciye bağlıdır. Ayarları taşımak için STVARV’de **Taşı** işlevini kullanın.

| TVARVC | Değer |
|---|---|
| `ZCHE_VIZITE_DEST` | SGK hedefi, varsayılan `ZCHE_VIZITE` |
| `ZCHE_VIZITE_ID_TABLE` / `ZCHE_VIZITE_ID_FIELD` | TC tablosu ve alanı |
| `ZCHE_VIZITE_AWART_1` … `ZCHE_VIZITE_AWART_4` | Vaka başına devamsızlık alt türü |
| `ZCHE_VIZITE_END_RULE` | `END` (rapor bitişi) / `KONTROL` (iş başı kontrolünden bir gün önce) |
| `ZCHE_VIZITE_OVERLAP` | `SKIP` (çakışmada yazma) / `HR` (HR kurallarını uygula) |
| `ZCHE_VIZITE_CLOSE` | `X` / boş |
| `ZCHE_VIZITE_MAX` | 1–50 |
| `ZCHE_VIZITE_FULL_TC` | `X` tam TC seçeneğini görünür yapar. |
| `ZCHE_VIZITE_WP` (`S`) | `LOW` işyeri adı · `HIGH` kasa hedefi |
| `ZCHE_VIZITE_WP_<ad>` (`S`) | `LOW` personel alanı + alt alan deseni (`WERKS` + `BTRTL`) |

İşyeri satırları `S`, kalan ayarlar `P` tipindedir.

<a name="raporlar"></a>

## 6. Raporları listeleyin

`ZCHE_VIZITE` ekranında **Açık raporlar**, **Açık raporlar (yerel TC filtresi)** veya **Onaylı raporlar** seçin. Sonuç ALV’de görünür.

Her iki açık rapor seçeneğinde **Poliklinik tarihi şundan önce** (`P_CUT`) alanını doldurun. SGK, poliklinik tarihi girilen tarihten kesinlikle önce olan kayıtları döndürür. Yerel TC filtresinde ayrıca geçerli 11 haneli TC numarası zorunludur. Bir `raporAramaTarihile` sorgusu yapılır ve dönen ilk 100 açık rapor tam TC numarasına göre SAP içinde süzülür. Varyantlar için `R_TCKN` parametresi korunmuştur. SGK doğrudan TC ile rapor arama metodunu kapatmıştır. [SGK kılavuzu](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf).

SGK’dan 100 kayıt gelirse yerel TC filtresinde hiç eşleşme bulunmasa bile uyarı çıkar. Aranan rapor ilk 100 kaydın dışında kalmış veya daha önce kapatılmış olabilir. SGK, işveren başına son 24 saatte iki sorgu sınırını ve asgari sorgu aralığını uygular (`1010`, `1011`). Program bu kodlarda durur. Kotanın gereksiz tüketilmemesi için sorguları ve test çalıştırmalarını HR ve Onay süreçleriyle birlikte planlayın.

**SGK’da okundu kapat** ayrı yetki ve onay ister. Arka planda kapatma yapılmaz. Kapatılan kayıt tarih aramasından ve HR akışından çıkar. Yerel TC filtresinde de görünmez. HR veya Onay işlemleri için gerekli raporları açık bırakın. Listenin dolması veya eşleşme bulunamaması otomatik yeni sorgu ya da kapatmaya yol açmaz.

Önceki sürümün seçim ekranı (TC seçeneğinin adı ve kesim tarihinin görünürlüğü değişti).

![Önceki Liste seçim ekranı](docs/img/S06-liste.png)

<a name="sap-hr"></a>

## 7. SAP HR’ye devamsızlık yazın

`ZCHE_VIZITE_HR` açık raporları alır, kimlik numarasını personel numarasıyla eşler, dönemi hesaplar ve sonuçları önizler. Listede `ESLESTI`, `BULUNAMADI`, `ZATEN_VAR` ve kayıt sonrası `YAZILDI` gibi durumlar yer alır. Canlı çalıştırmada `HR_INFOTYPE_OPERATION` üzerinden PA2001’e yazar. Kapatma seçeneği açıksa yalnız başarıyla yazılan kayıtlar için SGK kapatma adımını dener.

- **Test, hiçbir şey yazma** ile önizleyin.
- **Test: HR’de dene, geri al** kayıt çağrısını dener ve geri alır. Sisteminizde bir PA BAdI’si COMMIT yapıyorsa bu seçeneği kullanmayın.
- Birden fazla işyerinde çalışan yanlış işyerindeyse atlanır. İşyerlerinden biri eksik personel alanı eşlemesine sahipse rapor durur. Hem `SKIP` hem `HR` kuralı aynı tür ve aynı dönemi ikinci kez yazmayı önler.

Önceki sürümün HR ekranı.

![HR seçim ekranında test işaretli](docs/img/S06-hr.png)

<a name="bildirim"></a>

## 8. Çalışmazlık bildirimini kontrol edin

> [!WARNING]
> Çalışmazlık bildirimi SGK’nın geçici iş göremezlik ödeneği işlemini etkiler. Test seçeneğini açık bırakın ve canlı bildirimi yalnız yetkili işveren adına, doğrulanmış rapor ve çalışma durumuyla onaylayın. [SGK kılavuzu](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf)

`ZCHE_VIZITE_ONAY` ile **Çalışmazlık bildirimi**, **Personelim değildir** veya **Bildirimi iptal et** işlemini seçin. Rapor numaralarını tek tek girin. Program 18 haneyi aşan numaraları SGK’ya bağlanmadan reddeder.

- **Bildirim ve Personelim değildir** işlemlerinde **Poliklinik tarihi şundan önce** alanını doldurun. **Yerel TC filtresi (isteğe bağlı)**, SGK’dan dönen ilk 100 açık rapora uygulanır. Program bu listede girilen rapor numaralarını arar. Bir numara eksikse gönderim durur. Kesim tarihini, TC filtresini ve 100 kayıt uyarısını kontrol edin.
- **Çalışmazlık bildirimi** için **İstirahatte çalıştı mı** alanı boş başlar. Duruma göre **0 ÇALIŞMADI** veya **1 ÇALIŞTI** seçin.
- **Bildirimi iptal et** işleminde onaylı raporların tarih aralığını kullanın.

- **Test, hiçbir şey gönderme** varsayılan olarak işaretli. Sonuçta `HAZIR`, `ATLANDI`, `REDDEDILDI` veya canlı işlemde `GONDERILDI` görülebilir.
- Canlı işlem için `S_ICF` anahtarı `ZCHE_VIZITE_ONAY` gerekir. Her rapor ayrı onaylanır. İptal düğmesi kalan raporları durdurur. Arka plan işi ve batch input canlı bildirim gönderemez.
- Tarih bugünden sonra (`801`), rapor bitişinden sonra (`802`) veya poliklinik tarihinden önce (`803`) olamaz. Ödeme yapıldıysa iptal `905` dönebilir. Birden çok bildirim varsa iptal edilecek bildirim ID’sini girin.

Önceki sürümün Onay seçim ekranı (TC ve kesim tarihi alan etiketleri değişti).

![Bildirimde test seçili, çalışma durumu boş ve seçenekler açık](docs/img/S06-onay.png)

## 9. Yetkileri ayırın

| İşlem | Yetki |
|---|---|
| Kasa ve rapor okuma | `S_ICF` · `ICF_FIELD=DEST` · `ICF_VALUE` = kasa hedefi |
| Okundu kapat | `S_ICF` · `ICF_FIELD=DEST` · `ICF_VALUE=ZCHE_VIZITE_CLOSE` |
| Bildirim ve iptal | `S_ICF` · `ICF_FIELD=DEST` · `ICF_VALUE=ZCHE_VIZITE_ONAY` |
| SM59 değişiklikleri | `S_RFC_ADM` |
| Kurulum ayarlarını kaydetme | STVARV/TVARVC değiştirme yetkisi |
| HR yazımı | Sistemin standart HR/infotip yetkileri |

## 10. Şifrenin saklandığı yer

SGK, Vizite şifresini SOAP gövdesinde ister. ABAP SM59’un parola alanını okuyamadığından rapor şifreyi kasa hedefinin yol önekinden alır. Bu değer RFCDES’te düz metin olarak görülebilir. SM59 ve SE16 üzerinden erişimi yalnız yetkili yöneticilere verin. Kasa yolunu, SOAP içeriğini veya token’ı ekran görüntüsüne, hata kaydına ya da repoya koymayın. Ekrana girilen şifre varyanta veya arka plan işine yazılmaz.

Rapor şifreyi yalnız `uyg.sgk.gov.tr` hedefinde, SSL açık ve port `443` olduğunda gönderir. HTTP yönlendirmesini izlemez.

## 11. Vaka ve yanıt kodları

| Grup | Değerler |
|---|---|
| Vaka | 1 iş kazası · 2 meslek hastalığı · 3 hastalık · 4 analık |
| `nitelikDurumu` | 0 çalışmadı · 1 çalıştı |
| SGK yanıtı | 0 başarı · 105 giriş hatası, yeniden denenmez · 106 token süresi, bir kez yeniden giriş · 905 ödeme yapılmış |

Diğer yanıtlarda SGK’nın metni gösterilir.

## 12. Kişisel veriler

Sağlık verileri KVKK kapsamında özel nitelikli kişisel veridir. Varsayılan listelerde TC numarası `100******46` biçiminde maskelenir. Vizite bu entegrasyona tanı verisi sunmaz. Gerçek verileri örneklere ve destek paylaşımlarına koymayın. [KVKK rehberi](https://www.kvkk.gov.tr/Icerik/8184/Ozel-Nitelikli-Kisisel-Verilerin-Islenmesine-Iliskin-Rehber)

## 13. Kaynaklar

- [SGK WS_VİZİTE 4/A web servisi kılavuzu (PDF)](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf)
- [C# örnek istemcisi](https://github.com/oguzhanselamoglu/SgkViziteService)
- [A4H doğrulaması ve sınırlar](VALIDATION.tr.md)
