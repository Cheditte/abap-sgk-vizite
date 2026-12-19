# abap-sgk-vizite

[English](README.md) · [Türkçe](README.tr.md)

![SAP ve SGK Vizite bağlantısı, raporlar ve devamsızlık takvimi](docs/img/vizite-cover.png)

SAP’den SGK Vizite’ye bağlanıp iş göremezlik raporlarını listeleyebilir, SAP HR’de devamsızlık kaydı hazırlayabilir ve işveren bildirimlerini yönetebilirsiniz. SGK Vizite, Sosyal Güvenlik Kurumunun 4/A kapsamındaki istirahat raporları ve işveren bildirimleri için sunduğu hizmettir.

[SAP Community’de proje yazısını okuyun (İngilizce)](https://community.sap.com/t5/technology-blog-posts-by-members/connecting-sap-to-sgk-vizite-for-sick-leave-reports-and-employer/ba-p/14536561)

**Gerçek bir SGK işveren hesabıyla denenmedi.** SGK test hesabı bulunamadı; istekler SGK'nın yayımladığı WSDL'e uyar.

SGK, doğrudan TC ile rapor aramasını kapattı. Liste ve Onay raporlarında çalıştırma başına tarihle bir açık rapor sorgusu yapılır ve sonuç tam TC numarasıyla yerelde süzülebilir. Kesim tarihi hariçtir ve sorgu ilk 100 açık raporla sınırlıdır. Kapatılmış raporlar bu filtreyle bulunamaz. SGK işveren başına son 24 saatte en çok iki tarih sorgusuna izin verir ve sorgular arasında asgari süre uygular. Test çalıştırmaları dahil Liste, HR ve Onay raporlarının kullanımını birlikte planlayın. [SGK kılavuzu, s. 1, 3, 7 ve 14](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf).

Önce `ZCHE_VIZITE_CORE` include’unu, sonra `ZCHE_VIZITE_SETUP` raporunu SE38’e kopyalayıp etkinleştirin. Ardından işinize uygun raporları ekleyin. Mevcut kurulumu güncellerken değişen include ile `ZCHE_VIZITE` ve `ZCHE_VIZITE_ONAY` raporlarının aktivasyonunu birlikte planlayın. Özel Veri Sözlüğü nesnesi gerekmez. Program metinleri Türkçedir. Rehber iki dilde sunulur.

## Nereden başlamalı?

| Amacınız | Rehber |
|---|---|
| SGK kullanıcı kodu ve şifresinin nereden alınacağını öğrenmek | [SGK giriş bilgileri](WALKTHROUGH.tr.md#kurulum) |
| Programları kurup SAP bağlantısını yapmak | [Kurulum](WALKTHROUGH.tr.md#2-yalnız-gereken-programları-kurun) |
| Açık raporları, isteğe bağlı yerel TC filtresiyle süzülmüş açık raporları veya onaylı raporları görmek | [Raporları listeleme](WALKTHROUGH.tr.md#raporlar) |
| Raporu SAP HR devamsızlığına dönüştürmek | [SAP HR’ye yazma](WALKTHROUGH.tr.md#sap-hr) |
| İşveren bildirimi göndermek veya iptal etmek | [Çalışmazlık bildirimi](WALKTHROUGH.tr.md#bildirim) |
| Hangi testlerin yapıldığını görmek | [Doğrulama](VALIDATION.tr.md) |

## Kurulum ekranı

![A4H’de Türkçe kurulum alanları ve devamsızlık ayarları](docs/img/S02-kurulum.png)

Önceki 0.1.1 kaynağı için A4H/001’de beş nesne etkinleştirildi ve SAP_BASIS 816’da 68 tekil ABAP Unit testi geçti. Güncel değişiklik regresyon testleri içeriyor, SAP aktivasyonu ve ABAP Unit çalıştırması bekliyor. Kaynak SAP_BASIS 7.00 sözdizimini hedefler ve 72 sütun sınırına uyar. SAP HR yazımı için HR içeren bir sistem gerekir.

[Tasarım](DESIGN.md) · [Sürüm notları](CHANGELOG.md) · [MIT](LICENSE)

SAP ve SGK adları ve logoları ilgili hak sahiplerine aittir. Bu bağımsız proje adları ve logoları entegrasyonun iki tarafını tanımlamak için kullanır.
