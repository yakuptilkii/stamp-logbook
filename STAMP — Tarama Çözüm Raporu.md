# STAMP — Tarama Çözüm Raporu

Nov 12, 2026 · @Yakup

## Özet

Taramanın okuma kısmı çalışıyor; sorun okunan metinden doğru alanı seçen ayıklayıcıda. İki test taramasında ML Kit basılı metnin neredeyse tamamını 300–400 ms içinde okudu. Yanlış çıkan her alan, ayıklayıcının belgenin düzenini bilmemesinden kaynaklandı.

"Kusursuz" hedefini iki parçaya ayırmak gerekiyor, çünkü ikisi aynı yolla çözülmüyor:

- **Basılı belgeler (task card, work card):** Cihaz içinde, ML Kit ile yüksek doğruluğa ulaşılabilir. Gereken iş ayıklayıcıyı yeniden kurmak. Bu güncellemede yapılabilir.
- **El yazılı alanlar (ATL corrective action, tarih, mühür):** ML Kit burada güvenilir değil ve ayıklayıcıyı ne kadar iyileştirirsek iyileştirelim olmayacak. Test sayfasındaki bilgisayar üretimi el yazısında bile "ITEM" kelimesi "TEM", "IAW" kelimesi "IAN" okundu. Gerçek el yazısı için görseli okuyabilen bir bulut modeli gerekiyor.

Hiçbir tarama sistemi her belgede %100 doğru okumaz. Ulaşılabilir ve asıl önemli hedef şu: **uygulama asla sessizce yanlış veri yazmasın.** Emin olduğu alanı doldursun, emin olmadığını işaretlesin, bulamadığını boş bıraksın ve kullanıcı her alanı kaynağıyla yan yana görüp tek dokunuşla düzeltebilsin.

**Önerilen yol:**

1. Bu güncellemede ayıklayıcıyı yeniden kur (Faz 1–5). Basılı belgelerde hedef: alanların %95'i doğru, sıfır uydurma değer.
2. Gerçek belgelerle ölç (Faz 6).
3. El yazılı ATL'ler için hibrit yapıya geç: basılı alanlar cihazda kalır, yalnızca el yazılı blok kullanıcı izniyle bir bulut görsel modeline gider.

## Mevcut durum

İki hata ayıklama çıktısı var: basılı bir task card (test kiti TC-04) ve el yazısı taklitli bir ATL sayfası (ATL-05). İkisinde de görsel 1131×1600 px, okuma süresi 283 ve 368 ms.

| Alan | TC-04: çıkan | TC-04: doğrusu | ATL-05: çıkan | ATL-05: doğrusu |
| --- | --- | --- | --- | --- |
| Belge türü | Task card | Task card | Task card | **ATL** |
| Tescil | TC-DMC | TC-DMC | TC-DMD | TC-DMD |
| Uçak tipi | A321 | A321 | A330 | A330 |
| ATA | 12 | 12 | 21 | 21 |
| Referans | WO-260390 | WO-260390 | boş | **ATL 7788** |
| Yer | ATA | **AYT** | IST | IST |
| Açıklama | / İŞ TANIMI | **ENGINE OIL - CHECK LEVEL AND REPLENISH** | P/N On: S/N On: | **Corrective action metni** |
| Süre | boş | **0.5** | boş | boş (ATL'de yok) |
| Tarih | boş | boş (kart imzasız) | 2026-11-10 | 2026-11-10 (ama yanlış yerden alındı) |
| Onaylayıcı mührü | yok | yok (kart imzasız) | yok | **DMO 4239** |

TC-04'te 9 alandan 6'sı, ATL-05'te 9 alandan 6'sı doğru; bunlardan tarih tesadüfen doğru (uçuş tarihi ile onay tarihi aynı gün). Belge türü bu sayılara dahil değil. Yanlışların hiçbiri okuma hatası değil: doğru değerlerin hepsi (AYT, 0.5, ENGINE OIL…, 007788, DMO 4239) ham metinde var.

ML Kit'in ham metinde yaptığı gerçek okuma hataları şunlar. Hepsi ATL sayfasında:

| Belgede | Okunan | Tür |
| --- | --- | --- |
| № 007788 | Ne 007788 | Özel karakter |
| IST (el yazısı) | \|ST | Harf karışması |
| 11:48, 11:05 (el yazısı) | 11;48, 11;05 | Noktalama |
| ITEM DEFERRED IAW (el yazısı) | TEM DEFERRED IAN | Harf kaybı ve karışması |
| CAT C. (el yazısı) | CATC. | Boşluk kaybı |
| DMO 4239 (mühür, 2. kez) | MO h239 | Mühür içi yazı |
| TR.145.999 (örnek) | TR.145,999 (õmek) | Küçük punto |

Bu sayfadaki el yazısı bilgisayar fontundan üretilmiş bir taklit. Gerçek teknisyen yazısında hata oranı bundan belirgin biçimde yüksek olur.

## Kök nedenler

Yanlış alanların arkasında beş neden var. İlk dördü ayıklayıcıda ve düzeltilebilir; beşincisi ML Kit'in sınırı.

1. **Değer yanlış yönde aranıyor.** Ayıklayıcı etiketin sağındaki metni alıyor. Bu belgelerde değer etiketin altında. `STATION` etiketinin sağında `ATA` etiketi durduğu için yer "ATA" çıktı.
2. **Etiketler değer olarak kabul ediliyor.** "ATA", "İŞ TANIMI", "P/N On:" birer başlık; hiçbir alana değer olarak yazılmamalıydı. Biçim kontrolü de yok: yer alanına gelen değerin bir istasyon kodu olup olmadığına bakılmıyor.
3. **Belge türü ayırt edilmiyor.** ATL sayfası task card kurallarıyla okundu. ATL'nin sayfa numarası, madde blokları ve onay sütunu task card'da yok.
4. **Sayfanın düzeni kullanılmıyor.** ML Kit her satırın sayfadaki konumunu veriyor. Ayıklayıcı bunu yalnızca satırları birleştirmek için kullanıyor; sütunları ve blokları tanımıyor. ATL'de hangi metnin "Report", hangisinin "Corrective Action", hangisinin "Release" sütununda olduğu ancak konumdan anlaşılır.
5. **ML Kit el yazısını ve mühür içi yazıyı güvenilir okumuyor.** Basılı metinde hata neredeyse yok; el yazılı yaklaşık 20 satırın 5'inde hata var, üstelik bu taklit yazıda. Bu bir ayar sorunu değil, modelin basılı metin için eğitilmiş olmasının sonucu.

## Hedef yapı

Tarama beş adımlı bir akışa dönüşür; bulut yalnızca el yazılı ya da şüpheli alan varsa devreye girer.

&#91;embedded content: hedef tarama akışı · 5 adım, 1 karar\]

Hangi yoldan gelirse gelsin her değer onay ekranından geçer; hiçbir alan kullanıcı görmeden kaydedilmez.

## İyileştirmeler

Yedi faz var. İlk beşi bu güncellemenin işi ve hepsi cihaz içinde çalışır. Her faz bir öncekinin üstüne kurulur; sırayla yap ve her fazın sonunda test kitini yeniden tara.

### Faz 1 — Ayıklayıcı çekirdeği

- Bilinen tüm etiketleri tek bir listede topla; listedeki bir metin hiçbir alana değer olamaz.
- Değeri önce etiketin aynı satırdaki devamında, sonra aynı sütunda hemen alttaki hücrede ara.
- Her alana biçim kontrolü koy: tescil `TC-XXX`, yer üç harfli kod, süre sayı, ATA `NN` ya da `NN-NN-NN`, tarih bilinen üç biçimden biri. Biçime uymayan aday reddedilir.
- Hiçbir aday geçemezse alan boş kalır. Tahmin yok.
- Faz 1 ve Faz 2'nin kod örnekleri sohbette paylaşıldı.
- **Başarı kriteri:** TC-01…TC-04'te tescil, tip, ATA, referans, yer, açıklama ve süre doğru. TC-04'te tarih ve mühür boş.

### Faz 2 — Belge profilleri

- Taramanın ilk adımı belge türünü belirlemek olsun: metinde `TECHNICAL LOG` varsa ATL, `TASK CARD` / `WORK CARD` / `JOB CARD` varsa task card, hiçbiri yoksa genel profil.
- ATL profili: sayfa numarasından referans (`ATL 7788`), madde blokları, sütun sınırları, her blok için ayrı açıklama, tarih, istasyon ve mühür. Boş blok ve `SAME ITEM` atıflı blok madde üretmez.
- Bir sayfada birden fazla geçerli madde varsa hepsi listelenir, kullanıcı hangilerini ekleyeceğini seçer.
- Profiller kod içine gömülü değil, veri dosyası (JSON) olsun: etiket eş anlamlıları ve blok çapaları. Yeni bir operatörün formu geldiğinde kod değişmeden profil eklenir.
- **Başarı kriteri:** ATL-01 ve ATL-05'te 1 madde, ATL-02'de yalnızca 2. madde, ATL-03'te 2 madde, ATL-04'te 0 madde. Hepsinde referans doğru.

### Faz 3 — Okuma hatalarını onarma

ML Kit'in sık yaptığı hatalar öngörülebilir; alanın türünü bildiğimiz için düzeltebiliriz.

- Saat alanında `;` ve `.` karakterini `:` yap. Sayı beklenen yerde `O`→`0`, `l`/`I`→`1`, `S`→`5`; harf beklenen yerde tersi. `|`→`I`.
- Yer alanını bir istasyon listesiyle karşılaştır (IST, SAW, AYT, ADB, ESB ve kullanıcının daha önce girdikleri). Tek harf farklıysa listeye düzelt ve "kontrol et" olarak işaretle.
- Uçak tipini ve tescili kullanıcının önceki kayıtlarıyla karşılaştır: daha önce `TC-DMA` girildiyse `TC-DNA` okuması şüphelidir.
- ATA numarasını defter kataloğuna karşı doğrula: katalogda olmayan chapter reddedilir.
- **Başarı kriteri:** ATL-05'te `|ST` → `IST`, `11;48` → `11:48`. Onarılan her değer ekranda işaretli.

### Faz 4 — Görsel kalitesi

- OCR'dan önce görseli kontrol et: kısa kenar 1000 px'in altındaysa ya da bulanıksa taramayı başlatma, "Daha yakından ve düz çek" de.
- Kamera ile çekimde belge tarayıcıyı kullan (kenar bulma, düzleştirme). Galeriden gelen görselde telefonun yön bilgisini uygula.
- İlk okuma 10 satırdan az metin döndürürse görseli 90° ve 180° döndürüp yeniden dene, en çok metin vereni kullan.
- Okunan satır sayısı çok düşükse kullanıcıya bunu söyle; boş bir form gösterme.
- **Başarı kriteri:** K1 (yan), K6 (ters) düz hâlleriyle aynı sonucu verir. K5 (çok küçük) uyarı verir. K4 (bulanık) ya uyarı verir ya da yalnızca emin olduğu alanları doldurur.

### Faz 5 — Onay ekranı

Kullanıcının taramaya güveni bu ekranda oluşur. Okuma %95 doğru olsa da kalan %5'i yakalayan yer burası.

- Her alanın yanında güven durumu: dolduruldu, kontrol et, boş. Renk ve ikon birlikte.
- Alana dokununca belgede o değerin okunduğu bölge büyütülmüş olarak görünür. Kullanıcı okunan değeri kaynağıyla yan yana karşılaştırır.
- "Kontrol et" işaretli alanlar üstte toplanır; hepsi görülmeden "Onayla ve kaydet" etkinleşmez.
- El yazısından gelen her alan (ATL açıklaması, mühür) her zaman "kontrol et" ile gelir.
- Yanlış alan için hızlı düzeltme: belgedeki başka bir metne dokunup o alana atama.
- **Başarı kriteri:** Test kitindeki hiçbir belgede yanlış bir değer "dolduruldu" durumunda görünmüyor. Yanlışlar ya boş ya "kontrol et".

### Faz 6 — Ölçüm

- Test kitini otomatik teste çevir: her görselin ML Kit çıktısını (metin + konumlar) bir kez JSON olarak kaydet, ayıklayıcıyı bu dosyalarla telefonsuz test et. Her kod değişikliğinde 15 belgenin sonucu saniyeler içinde görülür.
- Alan bazında skor tut: doğru, boş, yanlış. En önemli sayı "yanlış"; hedefi sıfır.
- Gerçek belge topla: en az 20 task card ve 20 ATL sayfası, kişisel bilgiler karartılmış. Sentetik set yalnızca başlangıç; karar gerçek belgelerle verilir.
- Hata ayıklama ekranına "çıktıyı paylaş" butonu ekle (metin, konumlar, ayıklanan alanlar).
- **Başarı kriteri:** Gerçek basılı belgelerde alanların %95'i doğru, yanlış doldurulan alan oranı %1'in altında.

### Faz 7 — Kullanıcıdan öğrenme

- Kullanıcının onay ekranında yaptığı her düzeltmeyi cihazda sakla: hangi etiket, hangi değer.
- Aynı formda ikinci kez aynı düzeltme yapılırsa profil kendini günceller (ör. bu operatörde `STN` etiketi yer demek).
- Sık kullanılan değerler (istasyonlar, tescil listesi, onaylayıcı mühürleri) hem Faz 3'teki onarımda hem elle girişte öneri olarak kullanılır.
- **Başarı kriteri:** Aynı formun üçüncü taramasında, ilk ikisinde düzeltilen alanlar doğru geliyor.

## ML Kit dışındaki yollar

ML Kit basılı metin için yeterli; değiştirmek için bir neden görmüyorum. Alternatifler el yazısı ve karmaşık formlar için anlamlı. Beş seçenek var.

| Seçenek | Ne yapar | El yazısı | İnternet | Veri cihazdan çıkar mı | Maliyet | Ne zaman |
| --- | --- | --- | --- | --- | --- | --- |
| **A. Bulut görsel dil modeli** (Claude, Gemini, GPT gibi görsel okuyabilen modeller) | Görseli ve bir alan şemasını alır, doldurulmuş JSON döner. Düzeni, atıfları ("SAME ITEM NO.2") ve kısaltmaları anlar. | İyi | Gerekir | Evet | Tarama başına ücret | ATL ve el yazılı her belge |
| **B. Bulut belge OCR servisi** (Google Cloud Vision / Document AI, Azure Document Intelligence, AWS Textract) | El yazısını da okuyan OCR; metin ve konum döner. Alan seçimi yine bizim ayıklayıcıda. | Orta–iyi | Gerekir | Evet | Sayfa başına ücret | A istenmezse; okuma iyileşir ama anlama bizde kalır |
| **C. Hibrit** (önerilen) | Basılı alanlar cihazda ML Kit ile. Yalnızca el yazılı blok ya da düşük güvenli tarama, kullanıcı izniyle A'ya gider. | İyi | Yalnızca gerektiğinde | Yalnızca izinle, yalnızca ilgili bölge | Düşük; çoğu tarama ücretsiz kalır | Faz 1–6'dan sonra |
| **D. Başka bir cihaz içi OCR** (Tesseract, PaddleOCR; iOS'ta Apple Vision) | ML Kit'in yerine başka bir cihaz içi motor. | Zayıf | Gerekmez | Hayır | Ücretsiz | Önermiyorum: basılı metinde ML Kit zaten yeterli, el yazısında bunlar da yetersiz |
| **E. Taramadan kaçınan yollar** | Dijital task card PDF'ini içe aktar (metin katmanı hatasız okunur); karttaki barkod/QR'ı oku; son kullanılan değerlerle hızlı elle giriş. | Gerekmez | Gerekmez | Hayır | Ücretsiz | Taramayı tamamlar; PDF'i olan kullanıcı için en doğru yol |

### Neden hibrit

- Basılı belgelerde tarama anında, çevrimdışı ve ücretsiz kalır. Hangar içinde bağlantı olmayabilir.
- El yazısında görsel modeli tek gerçekçi çözüm. Bu sohbette senin gerçek ATL fotoğrafındaki el yazılı alanları (corrective action, AMM numaraları, tarih, mühür numarası) görselden okuyabildim; bilgisayarda denediğim klasik OCR (Tesseract) aynı satırları okuyamadı. O fotoğrafı ML Kit ile henüz ölçmedik.
- Buluta giden veri en aza iner: tüm sayfa değil, yalnızca ilgili madde bloğu kırpılıp gönderilir. Kaptan adı gibi kişisel bilgiler kırpılan bölgenin dışında kalır.

### Hibrit yapının gerektirdikleri

- **Aracı sunucu:** API anahtarı uygulamanın içine konmaz. Küçük bir sunucu fonksiyonu (ör. Cloud Functions) isteği alır, modele iletir, kullanım sınırı uygular.
- **Açık izin:** İlk kullanımda "Bu görsel okunmak üzere sunucuya gönderilecek" onayı; ayarlardan kapatılabilir. Bakım kayıtları operatörün ticari verisi ve kişisel veri içerebilir. Yayından önce gizlilik politikasını ve KVKK yükümlülüklerini bir hukukçuyla netleştir; ben hukukçu değilim.
- **Maliyet sınırı:** Kullanıcı başına günlük/aylık tarama kotası. Akıllı tarama ileride ücretli özellik olabilir.
- **Doğrulama aynı kalır:** Modelin döndürdüğü her alan Faz 1'deki biçim kontrolünden geçer ve onay ekranında "kontrol et" ile gelir. Model de yanılabilir; uydurma değer riskine karşı "emin değilsen boş bırak" talimatı ve şema zorunluluğu kullanılır.
- **Çevrimdışı davranış:** Bağlantı yoksa cihaz içi sonuç gösterilir, el yazılı alanlar boş kalır, görsel kayda eklenir ve "sonra tamamla" seçeneği sunulur.

Bu raporda servislerin güncel fiyatlarını ve Türkçe el yazısı desteğini araştırmadım. Seçim yapmadan önce A ve B'den birer adayı aynı 20 gerçek ATL sayfasıyla denemek ve fiyatları o gün kontrol etmek gerekiyor.

## Karar noktası

Bulut yoluna geçip geçmeme kararı Faz 6'daki ölçümle verilir, tahminle değil.

| Ölçüm (gerçek belgelerle) | Sonuç | Karar |
| --- | --- | --- |
| Basılı task card alanları | %95 ve üzeri doğru | Cihaz içi tarama yayına hazır |
| Basılı task card alanları | %95'in altında | Eksik kalan formlar için profil ekle, yeniden ölç |
| ATL basılı alanları (tescil, tip, sayfa no) | %95 ve üzeri doğru | ATL taraması "açıklamayı sen kontrol et" notuyla yayınlanabilir |
| ATL el yazılı alanları (açıklama, tarih, mühür) | %80'in altında doğru (beklenen) | Hibrit yapıya geç (seçenek C) |

Taramanın uygulamanın asıl çekiciliği olmasını istiyorsan, ATL desteğini hibrit yapı hazır olmadan "akıllı tarama" diye öne çıkarma. Yarım çalışan bir ATL taraması ilk izlenimi bozar. İlk sürümde task card taramasını öne çıkar, ATL'yi hibritle birlikte duyur.

## Senden gerekenler

- [ ] Hata ayıklama çıktısına her satırın konumunu (sol, üst, sağ, alt) ekle ve TC-01 ile ATL-02 için gönder. Sütun kurallarını gerçek konumlarla doğrulamam gerekiyor.
- [ ] Gerçek belge: en az 20 task card ve 20 ATL sayfası, isimler karartılmış. Farklı operatör ve farklı el yazıları ne kadar çoksa o kadar iyi.
- [ ] Senin ilk gönderdiğin gerçek ATL fotoğrafını (TC-MCM, № 004416) uygulamada tarayıp çıktısını gönder. ML Kit'in gerçek el yazısındaki durumunu ilk kez orada göreceğiz.
- [ ] Karar: bulut yolu için bir sunucu tarafı kurmaya ve tarama başına küçük bir maliyete açık mısın?
- [ ] Kullanıcıların task card'ları dijital PDF olarak alabiliyor mu? Alıyorsa PDF içe aktarma (seçenek E) en doğru ve en ucuz yol olur.
