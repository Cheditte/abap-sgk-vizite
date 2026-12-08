# abap-sgk-vizite

[English](README.md) · [Türkçe](README.tr.md)

![SAP ve SGK Vizite bağlantısı, raporlar ve devamsızlık takvimi](docs/img/vizite-cover.png)

SAP’den SGK Vizite’ye bağlanıp iş göremezlik raporlarını listeleyebilir, SAP HR’de devamsızlık kaydı hazırlayabilir ve işveren bildirimlerini yönetebilirsiniz. SGK Vizite, Sosyal Güvenlik Kurumunun 4/A kapsamındaki istirahat raporları ve işveren bildirimleri için sunduğu hizmettir.

[SAP Community’de proje yazısını okuyun (İngilizce)](https://community.sap.com/t5/technology-blog-posts-by-members/connecting-sap-to-sgk-vizite-for-sick-leave-reports-and-employer/ba-p/14536561)

**Gerçek bir SGK işveren hesabıyla denenmedi.** SGK test hesabı bulunamadı; istekler SGK'nın yayımladığı WSDL'e uyar.

Önce `ZCHE_VIZITE_CORE` include’unu, sonra `ZCHE_VIZITE_SETUP` raporunu SE38’e kopyalayıp etkinleştirin. Ardından işinize uygun raporları ekleyin. Özel Veri Sözlüğü nesnesi gerekmez. Program metinleri Türkçedir. Rehber iki dilde sunulur.

## Nereden başlamalı?

| Amacınız | Rehber |
|---|---|
| SGK kullanıcı kodu ve şifresinin nereden alınacağını öğrenmek | [SGK giriş bilgileri](WALKTHROUGH.tr.md#kurulum) |
| Programları kurup SAP bağlantısını yapmak | [Kurulum](WALKTHROUGH.tr.md#2-yalnız-gereken-programları-kurun) |
| Açık, TC ile veya onaylı raporları görmek | [Raporları listeleme](WALKTHROUGH.tr.md#raporlar) |
| Raporu SAP HR devamsızlığına dönüştürmek | [SAP HR’ye yazma](WALKTHROUGH.tr.md#sap-hr) |
| İşveren bildirimi göndermek veya iptal etmek | [Çalışmazlık bildirimi](WALKTHROUGH.tr.md#bildirim) |
| Hangi testlerin yapıldığını görmek | [Doğrulama](VALIDATION.tr.md) |

## Kurulum ekranı

![A4H’de Türkçe kurulum alanları ve devamsızlık ayarları](docs/img/S02-kurulum.png)

A4H/001’de beş nesne etkinleştirildi ve 68 tekil ABAP Unit testi geçti. Kaynak SAP_BASIS 7.00 sözdizimini hedefler ve 72 sütun sınırına uyar. Çalıştırma SAP_BASIS 816’da doğrulandı. SAP HR yazımı için HR içeren bir sistem gerekir.

[Tasarım](DESIGN.md) · [Sürüm notları](CHANGELOG.md) · [MIT](LICENSE)

SAP ve SGK adları ve logoları ilgili hak sahiplerine aittir. Bu bağımsız proje adları ve logoları entegrasyonun iki tarafını tanımlamak için kullanır.
