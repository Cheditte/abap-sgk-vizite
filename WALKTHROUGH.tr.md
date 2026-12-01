# SGK Vizite kurulum ve kullanım rehberi

[English](WALKTHROUGH.md) · [Türkçe](WALKTHROUGH.tr.md) · [Ana sayfa](README.tr.md)

![SAP, SM59 üzerinden SGK Vizite’ye SOAP ve HTTPS ile bağlanır](docs/img/vizite-flow.png)

SAP, SM59 üzerinden Vizite’ye SOAP istekleri gönderir. Dönen raporları listeleyebilir veya SAP HR’de devamsızlık hazırlayabilirsiniz. İşveren bildirimi SGK’ya ayrı bir işlemle gider.

<a name="kurulum"></a>

## 1. Vizite bilgilerini hazırlayın

Vizite kullanıcı adı, kısa işyeri kodu ve işyeri şifresini yetkili hesap yöneticisinden alın. Bu alana işyeri sicil numarası yerine kısa kod girilir. Yetkili hesabınızla [SGK Vizite giriş ekranında](https://uyg.sgk.gov.tr/vizite/welcome.do) oturum açmayı deneyin. e-Bildirge bilgilerinin Vizite web servisinde kullanılabildiği doğrulanmadı. Herkese açık bir Vizite test ortamı bilinmiyor.

## 2. Yalnız gereken programları kurun

SE38’de listedeki sırayla nesne oluşturun, ilgili kaynağı kopyalayıp yapıştırın ve etkinleştirin. Paket ve taşıma isteğini sisteminizin geliştirme sürecine göre seçin.

| Nesne | Tür | Başlık | Kullanım |
|---|---|---|---|
| [`ZCHE_VIZITE_CORE`](src/zche_vizite_core.prog.abap) | Include program | SGK Vizite: ortak çekirdek | Her zaman. SOAP, oturum, ayarlar ve maskeleme. |
| [`ZCHE_VIZITE_SETUP`](src/zche_vizite_setup.prog.abap) | Yürütülebilir rapor | SGK Vizite: kurulum ve ayarlar | Her zaman. Ayarlar, SM59 ve giriş testi. |
| [`ZCHE_VIZITE`](src/zche_vizite.prog.abap) | Yürütülebilir rapor | SGK Vizite: rapor listesi | Listeleme ve isteğe bağlı okundu kapatma. |
| [`ZCHE_VIZITE_HR`](src/zche_vizite_hr.prog.abap) | Yürütülebilir rapor | SGK Vizite: raporları PA2001'e yaz | SAP HR ve PA2001 devamsızlık yazımı. |
| [`ZCHE_VIZITE_ONAY`](src/zche_vizite_onay.prog.abap) | Yürütülebilir rapor | SGK Vizite: çalışmazlık bildirimi | Bildirim, personelim değildir ve iptal. |

ADT’de include için “used in multiple master programs” hatası çıkarsa include’u bir raporla birlikte etkinleştirin. SE38’de raporu seçip **Program → Yürüt → Birim testleri** ile testleri açın. A4H’de dört raporda ortak testler bir kez sayıldığında 66 test geçti. [Doğrulama](VALIDATION.tr.md)

## 3. STRUST ile SGK sertifikasına güvenin

Basis yöneticisi, `uyg.sgk.gov.tr` sertifika zincirini doğrulayıp güvenilen kök sertifikayı STRUST’ta **SSL istemci Anonim** PSE’sine ekler. Kurulum raporu sertifika yüklemez. Güven zinciri hatası bağlantı testinde `NO_TRUST` olarak tanınır.

## 4. Kurulum raporuyla ayarları yapın

SA38’de `ZCHE_VIZITE_SETUP` çalıştırın.

| Blok | Ne girilir |
|---|---|
| **TC numarası nerede** | `PA0770-MERNI`, `PA0002-PERID` veya başka tablo ve alan. Sistem adaylar için dolu ve geçerli TC sayılarını gösterir. |
| **Vaka başına devamsızlık türü** | Dört vaka için HR alt türlerini seçin. F4, `T554T` üzerinden değerleri arar. |
| **İşyeri (SGK) ve personel alanları** | Kısa işyeri kodu, Vizite kullanıcısı, gizli şifre ve personel alanı + alt alanı deseni. Örnek desen `1000*`. |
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
| `ZCHE_VIZITE_KEY_<kod>` | `vizite-key.invalid` · yol öneki `/<kullanıcı>/<işyeri kodu>/<şifre>` |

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
| `ZCHE_VIZITE_WP` (`S`) | `LOW` işyeri kodu · `HIGH` kasa hedefi |
| `ZCHE_VIZITE_WP_<kod>` (`S`) | `LOW` personel alanı + alt alan deseni (`WERKS` + `BTRTL`) |

İşyeri satırları `S`, kalan ayarlar `P` tipindedir.

<a name="raporlar"></a>

## 6. Raporları listeleyin

`ZCHE_VIZITE` ekranında **Açık raporlar**, **TC ile raporlar** veya **Onaylı raporlar** seçin. Sonuç ALV’de görünür. SGK bir açık rapor aramasında en çok 100 kayıt döndürür. 100 kayıt gelirse rapor uyarır. İşlenmemiş ilk kayıtlar sonraki kayıtların önünde kalabilir.

**SGK’da okundu kapat** ayrı yetki ve onay ister. Arka planda kapatma yapılmaz. Kapatılan kayıt tarih aramasından ve HR akışından çıkar. TC ile aramada görülebilir. HR’ye aktarılacak raporları bu adımda kapatmayın.

![Açık raporlar, TC ile raporlar ve onaylı raporlar seçimleri](docs/img/S06-liste.png)

<a name="sap-hr"></a>

## 7. SAP HR’ye devamsızlık yazın

`ZCHE_VIZITE_HR` açık raporları alır, kimlik numarasını personel numarasıyla eşler, dönemi hesaplar ve sonuçları önizler. Listede `ESLESTI`, `BULUNAMADI`, `ZATEN_VAR` ve kayıt sonrası `YAZILDI` gibi durumlar yer alır. Canlı çalıştırmada `HR_INFOTYPE_OPERATION` üzerinden PA2001’e yazar. Kapatma seçeneği açıksa yalnız başarıyla yazılan kayıtlar için SGK kapatma adımını dener.

- **Test, hiçbir şey yazma** ile önizleyin.
- **Test: HR’de dene, geri al** kayıt çağrısını dener ve geri alır. Sisteminizde bir PA BAdI’si COMMIT yapıyorsa bu seçeneği kullanmayın.
- Birden fazla işyerinde çalışan yanlış işyerindeyse atlanır. İşyerlerinden biri eksik personel alanı eşlemesine sahipse rapor durur. Hem `SKIP` hem `HR` kuralı aynı tür ve aynı dönemi ikinci kez yazmayı önler.

![HR seçim ekranında test işaretli](docs/img/S06-hr.png)

<a name="bildirim"></a>

## 8. Çalışmazlık bildirimini kontrol edin

> [!WARNING]
> Çalışmazlık bildirimi SGK’nın geçici iş göremezlik ödeneği işlemini etkiler. Test seçeneğini açık bırakın ve canlı bildirimi yalnız yetkili işveren adına, doğrulanmış rapor ve çalışma durumuyla onaylayın. [SGK kılavuzu](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf)

`ZCHE_VIZITE_ONAY` ile **Çalışmazlık bildirimi**, **Personelim değildir** veya **Bildirimi iptal et** işlemini seçin. Rapor ID’lerini tek tek girin ve çalıştırma sınırını kontrol edin. **İstirahatte çalıştı mı** alanı boş başlar. Gerektiğinde **0 ÇALIŞMADI** veya **1 ÇALIŞTI** seçin.

- **Test, hiçbir şey gönderme** varsayılan olarak işaretli. Sonuçta `HAZIR`, `ATLANDI`, `REDDEDILDI` veya canlı işlemde `GONDERILDI` görülebilir.
- Canlı işlem için `S_ICF` anahtarı `ZCHE_VIZITE_ONAY` gerekir. Her rapor ayrı onaylanır. İptal düğmesi kalan raporları durdurur. Arka plan işi ve batch input canlı bildirim gönderemez.
- Tarih bugünden sonra (`801`), rapor bitişinden sonra (`802`) veya poliklinik tarihinden önce (`803`) olamaz. Ödeme yapıldıysa iptal `905` dönebilir. Birden çok bildirim varsa iptal edilecek bildirim ID’sini girin.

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
