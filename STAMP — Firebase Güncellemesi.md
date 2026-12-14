# STAMP — Firebase Güncellemesi

Nov 15, 2026 · @Yakup

## Özet

Tarama ekranına ikinci bir seçenek ekleniyor: **AI ile tara**. Bu seçenek görseli Firebase AI Logic üzerinden Google'ın Gemini modeline gönderir, model alanları doldurur, kullanıcı onay ekranında kontrol edip kaydeder. Mevcut cihaz içi tarama (ML Kit) yerinde kalır ve varsayılan olmaya devam eder.

Bu yol seçildi çünkü en az parçalı çözüm:

- Kendi sunucunu kurman gerekmiyor; uygulama modeli doğrudan çağırır ve API anahtarı uygulamanın içine girmez.
- Flutter için resmî paket var (`firebase_ai`).
- Kötüye kullanıma karşı koruma (App Check) ve uzaktan ayar (Remote Config) aynı platformda hazır.
- Servisin kendisi ücretsiz; yalnızca model kullanımı faturalanır.

Bedeli: yalnızca Gemini modelleri kullanılabilir. Gemini el yazılı ATL'yi yeterince iyi okumazsa bu yol işe yaramaz. Bu yüzden ilk faz, entegrasyona başlamadan önce yapılacak kısa bir okuma testi.

Özellik ilk sürümde herkese açık ve ücretsiz olur, ama uzaktan açılıp kapatılabilen bir anahtarın arkasında durur. Düzgün çalıştığı ölçülürse ileride Pro sürümün özelliği olarak sunulur; altyapı buna şimdiden hazırlanır.

## Kapsam

| Bu güncellemede var | Bu güncellemede yok |
| --- | --- |
| Firebase projesi ve uygulamaya bağlantı | Kendi sunucun ya da OpenRouter bağlantısı |
| Tarama ekranında "AI ile tara" seçeneği | Cihaz içi taramanın kaldırılması (kalıyor) |
| İzin ekranı ve gizlilik metni | Kullanıcı hesabı, giriş ekranı |
| ATL ve task card için model talimatı ve çıktı şeması | Ödeme, abonelik, Pro sürüm satışı |
| Günlük tarama sınırı ve uzaktan kapatma anahtarı | Kayıtların buluta yedeklenmesi |
| Sonuçların mevcut onay ekranına bağlanması | Kendi modelini eğitme |
| Ölçüm: test kiti ve gerçek ATL sayfaları | iOS sürümü (Android yayını öncelikli) |

## Kullanıcı akışı

Kullanıcı tarama ekranında iki yoldan birini seçer; ikisi de aynı doğrulamadan geçip aynı onay ekranına çıkar.

&#91;embedded content: tarama akışı · iki yol, tek onay ekranı\]

Bağlantı yoksa ya da günlük sınır dolduysa sağdaki yol kapanır: görsel kayda eklenir, kullanıcı elle devam eder ya da sonra yeniden tarar.

## Fazlar

Dokuz faz var. Sırayla yap; her fazın sonunda başarı kriterini kontrol etmeden sonrakine geçme.

### Faz 0 — Okuma testi (uygulamaya dokunmadan)

Entegrasyona başlamadan önce Gemini'nin el yazılı ATL'yi okuyup okuyamadığını gör. Bu test bir gün sürer ve tüm güncellemenin anlamlı olup olmadığını söyler.

- İsimleri karartılmış 20–30 gerçek ATL sayfası topla; farklı el yazıları ve farklı çekim koşulları olsun.
- Her sayfanın doğru cevabını elle yaz (test kitindeki `ground_truth.json` biçiminde).
- Sayfaları Google AI Studio'da ya da küçük bir betikle Gemini'ye Faz 4'teki talimatla gönder.
- Alan bazında say: doğru, boş, yanlış.
- **Başarı kriteri:** El yazılı alanların (açıklama, tarih, istasyon, mühür) en az %80'i doğru, yanlış doldurulan alan %5'in altında. Altındaysa dur; başka bir modelle ve tek bir bulut fonksiyonuyla ilerlemek gerekir.

### Faz 1 — Firebase projesi

- Firebase konsolunda "STAMP" projesini oluştur.
- Android uygulamasını paket adıyla kaydet ve uygulamayı projeye bağla (FlutterFire kurulum aracı yapılandırma dosyalarını üretir).
- Uygulama açılışında Firebase'i başlat.
- Faturalandırma hesabına bütçe uyarısı koy (ör. aylık küçük bir tutarda e-posta uyarısı).
- Paket adını bu aşamada gözden geçir (bkz. Riskler).
- **Başarı kriteri:** Uygulama açılıyor, Firebase konsolunda cihaz bağlı görünüyor, mevcut özelliklerde değişiklik yok.

### Faz 2 — AI Logic ve model

- Konsolda Firebase AI Logic'i aç ve sağlayıcı olarak Gemini Developer API'yi seç. Bu sağlayıcıyla ücretsiz başlanabiliyor; Vertex AI sağlayıcısı kullanıma göre ödemeli plan istiyor.
- Uygulamaya `firebase_ai` paketini ekle.
- Modeli seç: görsel okuyabilen, hızlı ve ucuz sınıftan güncel bir Gemini modeli. Model adları sık değişiyor ve eskileri kapatılıyor; adı Firebase belgelerindeki güncel listeden al.
- Model adını uygulamanın içine yazma; Faz 3'teki uzaktan ayardan oku.
- **Başarı kriteri:** Uygulamadan gönderilen tek bir test görseline modelden metin yanıtı geliyor.

### Faz 3 — Güvenlik ve uzaktan ayar

- **App Check:** Android için Play Integrity sağlayıcısını kur, geliştirme cihazın için hata ayıklama belirteci ekle, sonra AI Logic için zorunlu kıl. Bu adım, uygulamanın dışından gelen istekleri engeller.
- **Remote Config:** şu ayarları tanımla ve uygulamada oku:

| Ayar | Ne işe yarar | Başlangıç değeri |
| --- | --- | --- |
| `ai_scan_enabled` | Özelliği uzaktan açar ya da kapatır (acil durum anahtarı) | kapalı |
| `ai_model` | Kullanılacak model adı | Faz 2'de seçilen |
| `ai_prompt_version` | Hangi talimat sürümünün kullanılacağı | 1 |
| `ai_daily_limit` | Cihaz başına günlük tarama sayısı | 10 |
| `ai_min_app_version` | Özelliğin çalışacağı en düşük uygulama sürümü | bu sürüm |

- **Başarı kriteri:** App Check zorunluyken uygulama çalışıyor. `ai_scan_enabled` konsoldan kapatılınca seçenek uygulamada kayboluyor, uygulama güncellemesi gerekmeden.

### Faz 4 — Talimat ve çıktı şeması

Taramanın kalitesini bu faz belirler. Model aynı kalır; fark, ona ne söylediğinde.

- **Çıktı şeması:** Model serbest metin değil, sabit bir yapı döndürsün: belge türü, referans, tescil, uçak tipi ve bir madde listesi. Her maddede açıklama, tarih, istasyon, onaylayıcı mührü, ATA ve AMM/MEL referansları. Her alanın yanında bir güven değeri (yüksek, orta, düşük).
- **Belge bilgisi:** ATL'nin düzeni (Report, Corrective Action, Release sütunları; madde blokları; sayfa numarasından `ATL 4416` biçiminde referans) ve task card düzeni.
- **Kurallar:** emin değilsen boş bırak; "SAME ITEM" atıflı maddeyi atla; arıza yoksa (NIL) madde üretme; kaptan adı gibi kişi adlarını döndürme; tarihi belgedeki gibi oku, tahmin etme.
- **Sözlük:** AMM, IAW, MEL, C/W, OPS TEST, R/I gibi kısaltmalar; istasyon kodları; mühür biçimi (harf öneki + numara).
- **İpucu:** Kullanıcının daha önce girdiği tesciller, istasyonlar ve mühürler isteğe eklenir; model belirsiz okumalarda bunları kullanır.
- **Örnekler:** Doğru çıktısıyla birlikte 2–3 gerçek sayfa.
- Talimatı sürümle ve uygulamanın dışında tut (Remote Config ya da Firebase'in sunucu tarafı talimat şablonları). Böylece uygulama güncellemesi çıkarmadan iyileştirilebilir.
- **Başarı kriteri:** Test kitindeki ATL-02'de yalnızca 2. madde, ATL-03'te iki madde, ATL-04'te sıfır madde dönüyor. Çıktı her seferinde şemaya uyuyor.

### Faz 5 — Uygulama entegrasyonu

- **Seçenek:** Tarama ekranında iki yol: "Hızlı tara" (cihazda, çevrimdışı, ücretsiz) ve "AI ile tara" (el yazısı ve ATL için). İkincisinin altında tek satır açıklama: "Görsel okunmak üzere gönderilir."
- **Akıllı öneri:** Hızlı tarama belgenin ATL olduğunu anlarsa ya da çok az alan doldurabildiyse "AI ile tekrar dene" önerisi göster.
- **Görsel hazırlığı:** Yönü düzelt, uzun kenarı yaklaşık 2000 piksele küçült, JPEG olarak gönder. Kullanıcıya kırpma imkânı ver; yalnızca ilgili maddeyi çerçeveleyebilsin.
- **Bekleme:** İlerleme göstergesi ve iptal butonu; 30 saniyede yanıt gelmezse zaman aşımı.
- **Hata durumları:** bağlantı yok, sınır doldu, model reddetti, şemaya uymayan yanıt. Her biri için kısa ve net bir mesaj; görsel kayda eklenir ve kullanıcı elle devam edebilir.
- **Sonuç:** Model çıktısı mevcut onay ekranına bağlanır. Birden fazla madde varsa kullanıcı seçer.
- **Doğrulama:** Modelden gelen her alan, cihaz içi taramadaki aynı biçim kontrolünden geçer. Basılı alanlar (tescil, tip, sayfa no) ML Kit okumasıyla karşılaştırılır; uyuşmazlık varsa alan "kontrol et" olur. El yazısından gelen alanlar ve güveni düşük alanlar her zaman "kontrol et" ile gelir.
- **Başarı kriteri:** Gerçek ATL fotoğrafın (TC-MCM, № 004416) tarandığında 2. madde doğru alanlarla onay ekranına geliyor, 1. madde gelmiyor. Uçak modundayken uygulama çökmüyor ve anlaşılır bir mesaj veriyor.

### Faz 6 — Kota ve maliyet

- Cihazda günlük sayaç tut; `ai_daily_limit` değerine ulaşınca seçenek o gün için kapanır ve kalan hak ekranda görünür.
- Firebase konsolundaki AI izleme ekranından istek sayısını, gecikmeyi ve kullanımı haftalık kontrol et.
- Bütçe uyarısı geldiğinde `ai_scan_enabled` anahtarıyla özelliği kapatabildiğini bir kez dene.
- Cihazdaki sayaç uygulama verisi silinerek sıfırlanabilir. Ücretsiz dönemde bu kabul edilebilir; Pro sürümde yeterli değil (bkz. Pro sürüme hazırlık).
- **Başarı kriteri:** 11. tarama denemesinde "bugünkü hakkın doldu" mesajı çıkıyor. Konsolda istekler görünüyor.

### Faz 7 — İzin ve gizlilik

- **İzin ekranı:** "AI ile tara" ilk kez seçildiğinde gösterilir: görselin Google'ın yapay zekâ servisine gönderileceği, ne için kullanılacağı ve ayarlardan kapatılabileceği yazar. Onay verilmeden görsel gönderilmez.
- **Uyarı:** Kullanıcıya, işvereninin belge paylaşım kurallarına uyması gerektiğini ve mümkünse yalnızca ilgili maddeyi çerçevelemesini hatırlat.
- **Gizlilik politikası:** stamplogbook.app üzerindeki metne yapay zekâ taramasını, gönderilen veriyi ve hizmet sağlayıcıyı ekle.
- **Play Console:** Veri güvenliği formunda fotoğrafların üçüncü tarafa gönderildiğini beyan et.
- **Hukuk:** Bakım kayıtları operatörün ticari verisi ve kişisel veri içerebilir; veri yurt dışına çıkıyor. KVKK yükümlülüklerini yayından önce bir hukukçuyla netleştir. Bu rapor hukuki görüş değildir.
- Sağlayıcının gönderilen veriyi saklayıp saklamadığını ve model eğitiminde kullanıp kullanmadığını seçtiğin sağlayıcının (Gemini Developer API ya da Vertex AI) güncel koşullarından kontrol et; ikisi farklı olabilir.
- **Başarı kriteri:** İzin verilmeden hiçbir görsel cihazdan çıkmıyor. Gizlilik politikası ve Play formu güncel.

### Faz 8 — Ölçüm ve yayın

- Test kitinin 15 görselini ve Faz 0'daki gerçek ATL sayfalarını uygulamanın içinden tara; sonuçları doğru cevaplarla karşılaştır.
- Yanıt süresini ölç: görsel seçiminden onay ekranına kadar.
- Yayın sırası: önce anahtar kapalıyken sürümü yayınla, sonra kendi cihazında aç, sonra küçük bir test grubunda, en son herkese.
- İlk haftalarda kullanıcıların onay ekranında en çok hangi alanı düzelttiğini (içerik değil, yalnızca alan adı) say; talimatı buna göre iyileştir.
- **Başarı kriteri:** Gerçek ATL sayfalarında el yazılı alanların en az %80'i doğru, yanlış doldurulan alan %5'in altında, test kitindeki NIL ve boş kartlarda sıfır uydurma değer. Ortalama süre 15 saniyenin altında.

## Pro sürüme hazırlık

Bu güncellemede satış yok, ama üç şey şimdiden doğru kurulursa Pro'ya geçiş küçük bir iş olur.

- **Tek bir yetki kontrolü.** Uygulamada "bu kullanıcı AI ile tarayabilir mi, günde kaç kez" sorusunu tek bir yerde sor. Bugün cevabı Remote Config'ten gelir; ileride satın alma durumundan gelir. Tarama kodu değişmez.
- **İki kademeli sınır.** Ayarları şimdiden iki değer taşıyacak şekilde düşün: ücretsiz kullanıcı sınırı ve Pro sınırı. İlk sürümde ikisi aynı olur.
- **Deneme mantığı.** Pro'ya geçildiğinde ücretsiz kullanıcıya ayda birkaç AI taraması bırakmak, özelliği denetmenin en kolay yolu.

Pro'ya geçerken eklenmesi gerekenler:

| İş | Neden |
| --- | --- |
| Google Play uygulama içi satın alma ya da abonelik | Ödeme |
| Anonim Firebase kimliği + sunucu tarafında sayaç (Firestore) | Cihazdaki sayaç sıfırlanabilir; ücretli özellikte sınır sunucuda tutulmalı |
| Satın almanın doğrulanması | Sahte satın alma bildirimlerine karşı |
| Tarama başı maliyet hesabı | Fiyatı belirlemek için: Faz 8'de ölçülen ortalama maliyet × beklenen kullanım |

Pro kararı için ölçü: Faz 8'deki başarı kriteri gerçek kullanıcılarla en az bir ay boyunca tutuyorsa ve kullanıcılar özelliği tekrar tekrar kullanıyorsa özellik satılmaya hazırdır.

## Riskler ve sınırlar

| Risk | Etkisi | Önlem |
| --- | --- | --- |
| Gemini el yazısını yeterince iyi okumaz | Güncellemenin amacı boşa çıkar | Faz 0 testi; geçemezse başka model + tek bulut fonksiyonu |
| Model olmayan bir değeri uydurur | Deftere yanlış kayıt girer | "Emin değilsen boş bırak" kuralı, biçim kontrolü, ML Kit ile karşılaştırma, zorunlu kullanıcı onayı |
| Maliyet beklenenden hızlı artar | Beklenmeyen fatura | Günlük sınır, bütçe uyarısı, uzaktan kapatma anahtarı |
| Model adı kullanımdan kalkar | Özellik bir gün aniden çalışmaz | Model adı Remote Config'te; konsoldan değiştirilir |
| Hangar içinde bağlantı yok | AI taraması çalışmaz | Hızlı tara her zaman çalışır; görsel kayda eklenir, sonra taranır |
| Veri gizliliği | Operatör verisi üçüncü tarafa gider | Açık izin, kırpma, gizlilik politikası, hukuki görüş |
| Tek sağlayıcıya bağımlılık | Fiyat ya da koşul değişirse seçenek yok | Model çağrısını uygulamada tek bir yerde tut; gerekirse arkası değiştirilir |
| Paket adında "shgm" geçiyor (`com.shgm.logbook.logbook`) | Resmî kurumla bağlantı izlenimi verebilir; Play incelemesinde sorun çıkabilir | Yayından önce değiştir. Paket adı ilk yayından sonra değiştirilemez ve Firebase kaydı da bu ada bağlanır; Faz 1'den önce karar ver |

Bu yol da her sayfayı hatasız okumaz; bazı el yazılarını insan da okuyamaz. Hedef, okunanın doğru, okunamayanın boş ve her kaydın kullanıcı onayından geçmiş olması.

## Senden gerekenler

- [ ] 20–30 gerçek ATL sayfası, isimler karartılmış (Faz 0 için). Gönderirsen doğru cevap dosyasını ve model talimatının ilk sürümünü ben hazırlarım.
- [ ] Paket adı kararı: `com.shgm.logbook.logbook` kalacak mı, değişecek mi?
- [ ] iOS sürümü planlanıyor mu? Planlanıyorsa App Check ve kurulum adımları iOS için de yapılır; bu rapor yalnızca Android'i varsayıyor.
- [ ] Aylık bütçe sınırı: bütçe uyarısının hangi tutarda geleceği.
- [ ] Günlük ücretsiz tarama sayısı: 10 uygun mu?
- [ ] Gizlilik politikası ve KVKK için hukuki görüş.

## Kaynaklar

Firebase AI Logic ile ilgili bilgiler 15 Kasım 2026'da Firebase'in kendi sayfalarından alındı. Servisi kendim denemedim; güncel model adları, fiyatlar ve Türkiye'den kullanım koşulları kurulumdan önce konsoldan doğrulanmalı.

- [Firebase AI Logic belgeleri](https://firebase.google.com/docs/ai-logic): uygulamadan doğrudan Gemini çağrısı, görsel girdi, Flutter paketi, App Check, Remote Config ve sunucu tarafı talimat şablonları
- [Firebase AI Logic ürün sayfası](https://firebase.google.com/products/firebase-ai-logic): sunucu kurmadan kullanım, konsolda AI izleme, servis ücretsiz ve kullanım model fiyatıyla faturalanır
- [Firebase AI Logic (eski adıyla Vertex AI in Firebase)](https://firebase.google.com/products/vertex-ai-in-firebase): Gemini Developer API ile ücretsiz başlangıç, Vertex AI seçeneği
