# STAMP — Follow-Up Güncellemesi

Nov 15, 2026 · @Yakup

## Özet

Ana sayfaya üçüncü modül ekleniyor: **Follow-Up**, teknisyenin arıza defteri. Logbook "ne yaptım" sorusunu, Experience "nerede, hangi uçakta yaptım" sorusunu cevaplar. Follow-Up ise "bu arızayı daha önce gördüm, neydi çözümü?" sorusunu cevaplar.

Modülün değeri tek bir şeye bağlı: **teknisyen aylar sonra geri döndüğünde aradığı notu birkaç saniyede bulabilmeli.** Bu yüzden tasarımın merkezinde üç şey var:

1. **Hızlı kayıt.** Vardiya arasında 30 saniyede not alınabilmeli. Tek zorunlu alan başlık; gerisi sonra tamamlanır.
2. **Yapılı alanlar.** Arıza mesajı, ATA chapter, uçak tipi, parça numarası ayrı alanlarda tutulur. Serbest metin aranabilir; ama filtreleme ve gruplama ancak yapılı alanlarla çalışır.
3. **Güçlü arama.** Tüm alanlarda, Türkçe karakterlere ve yazım farklarına duyarsız, arıza kodunu ve parça numarasını tanıyan bir arama.

Tüm notlar cihazda tutulur, çevrimdışı çalışır ve mevcut yedekleme özelliğine dahil edilir.

## Kapsam

| Bu güncellemede var | Bu güncellemede yok |
| --- | --- |
| Ana sayfada Follow-Up modül kartı (Logbook ve Experience'ın altında) | Notların başka kullanıcılarla paylaşılması, ortak not defteri |
| Not ekleme, düzenleme, silme, sabitleme | Bulut senkronizasyonu (yedekleme dışında) |
| Durum takibi: Açık, İzleniyor, Çözüldü | Not içinde AI ile otomatik özet ya da çözüm önerisi |
| Takip hatırlatıcısı (yerel bildirim) | Sesli not |
| Biçimlendirilmiş filtreler, kayıtlı filtreler, etiketler | AMM/TSM belgelerine erişim ya da bağlantı |
| Tam metin arama | Not şablonlarını kullanıcının kendisinin tasarlaması |
| Fotoğraf ekleme (en fazla 5) |  |
| Logbook ve Experience kayıtlarına bağlantı |  |
| Notu metin ya da PDF olarak dışa aktarma |  |
| Yedekleme ve geri yüklemeye dahil edilme |  |

OJT kartı "Yakında" olarak en alta iner; ana sayfa sırası Logbook, Experience, Follow-Up, OJT olur.

## Bir not neyi tutar

Bir not üç katmandan oluşur: **kimlik** (ne, ne zaman, ne durumda), **arıza bağlamı** (hangi sistem, hangi uçak, hangi mesaj) ve **içerik** (belirti, neden, çözüm). Yalnızca başlık zorunlu; diğer tüm alanlar sonra doldurulabilir.

| Alan | Zorunlu | Örnek | Not |
| --- | --- | --- | --- |
| Başlık | Evet | Pack 1 kalkıştan sonra fault | Tek satır, listede görünen metin |
| Tür | Hayır (varsayılan: Arıza) | Arıza / İpucu / Prosedür / Bilgi | Arıza dışı notlar da tutulabilsin: tork değeri, kısayol, sık yapılan hata |
| Durum | Hayır (varsayılan: Açık) | Açık / İzleniyor / Çözüldü | Yalnızca Arıza türünde görünür |
| Tarih | Otomatik | 13.11.2026 | Değiştirilebilir |
| ATA chapter | Hayır | 21 · Air Conditioning | Mevcut ATA listesinden seçilir, alt bölüm (21-51) isteğe bağlı |
| Uçak tipi | Hayır | A330-300 | Uygulamadaki mevcut tip listesi |
| Tescil | Hayır | TC-DMB | Boş bırakılabilir; tekrar eden arızayı aynı uçakta takip etmek için yararlı |
| İstasyon | Hayır | IST |  |
| Arıza mesajı / kodu | Hayır | AIR PACK 1 FAULT | Birden fazla girilebilir; ECAM, EICAS, CMC, BITE kodları |
| Belirti | Hayır | Kalkıştan \~5 dk sonra uyarı, yerde tekrarlanmıyor | Serbest metin |
| Neden | Hayır | Flow control valve sense line gevşek | Serbest metin |
| Çözüm / yapılan iş | Hayır | Sense line sıkıştırıldı, konnektör temizlendi, ops test OK | Serbest metin |
| Referanslar | Hayır | AMM 21-51-51, TSM 21-51-00-810-801 | Birden fazla; AMM, TSM, IPC, SB, MEL türüyle |
| Parça numaraları | Hayır | P/N 3291578-4 | Birden fazla; sökülen ve takılan ayrı |
| Etiketler | Hayır | #tekrarlayan #soğuk-hava | Kullanıcının kendi etiketleri |
| Fotoğraflar | Hayır | 2 fotoğraf | En fazla 5; cihazda sıkıştırılarak saklanır |
| Takip tarihi | Hayır | 20.11.2026 | Bildirim gönderir |
| Bağlantılar | Hayır | Logbook 21-00 / 3, Experience kaydı | İki yönlü: kayıttan da nota gidilir |
| Sabitlendi | Hayır | Evet | Listenin en üstünde durur |

Belirti, neden ve çözümü ayrı alanlarda tutmak bilinçli bir seçim. Arama hepsini birlikte tarar; ama liste görünümünde "çözüm" alanının ilk satırı ayrıca gösterilir, böylece teknisyen notu açmadan cevabı görebilir.

Gizlilik: Formda kaptan ya da kişi adı, şirket adı için alan yok. Tescil isteğe bağlı ve dışa aktarmada gizlenebilir.

## Ekranlar ve gezinme

Modül, Logbook'taki düzenin aynısını izler: alt gezinmede dört sekme ve not eklemek için bir "+ Not" butonu. Kullanıcı modülü ilk kez açtığında tanıdık bir yapı görür.

&#91;embedded content: Follow-Up ekran haritası · 3 giriş, 4 sekme, 3 ekran\]

| Ekran | İçerik |
| --- | --- |
| Notlar | Kayıtlı filtre kısayolları, filtre çipleri, not kartları (başlık, arıza mesajı, çözümün ilk satırı, ATA, tip, durum) |
| Bölümler | Gruplama seçici ve gruplar; gruba dokununca o grubun notları |
| Takip | Açık ve izlenen notlar, takip tarihine göre; tarihi geçenler üstte |
| Ara | Arama kutusu, son aramalar, öneriler, filtreli sonuçlar |
| Not detayı | Tüm alanlar, fotoğraflar, zaman çizelgesi, bağlı kayıtlar; düzenle, durum değiştir, paylaş |

Ana sayfa kartı diğer modüllerle aynı biçimde durur: ikon, "Follow-Up" başlığı, "Arızaların ve çözümlerin" alt metni ve durum satırı ("24 not · 3 takipte").

## Bölümlendirme ve filtreleme

Not sayısı yüzleri geçtiğinde liste tek başına işe yaramaz. Notlar üç farklı şekilde düzenlenir: gruplama, filtre ve sıralama. Üçü birlikte kullanılabilir.

### Gruplama (Bölümler sekmesi)

Bölümler sekmesi notları klasör gibi gösterir. Üstte bir seçici var; kullanıcı hangi alana göre gruplanacağını seçer:

| Gruplama | Görünüm | Ne için |
| --- | --- | --- |
| ATA chapter (varsayılan) | ATA 21 · Air Conditioning (12 not, 2 açık) | "Bu sistemde ne biliyorum?" |
| Uçak tipi | A330-300 (34 not) | Tip eğitimine hazırlık, tipe özgü arızalar |
| Tescil | TC-DMB (5 not, 1 izleniyor) | Aynı uçakta tekrarlayan arıza |
| Etiket | #tekrarlayan (7 not) | Kullanıcının kendi kategorileri |
| Ay | Kasım 2026 (9 not) | Zaman içinde geriye bakmak |

Her grubun yanında not sayısı ve açık/izlenen sayısı görünür. Boş gruplar gösterilmez.

### Filtreler

Notlar ve Ara ekranlarının üstünde yatay kayan filtre çipleri bulunur. Bir çipe dokununca alt sayfa açılır ve birden fazla değer seçilebilir.

- **Durum:** Açık, İzleniyor, Çözüldü
- **Tür:** Arıza, İpucu, Prosedür, Bilgi
- **ATA chapter**, **Uçak tipi**, **Tescil**, **İstasyon**, **Etiket**
- **Tarih aralığı:** son 7 gün, son 30 gün, bu yıl, özel aralık
- **İçerik:** fotoğrafı olan, çözümü yazılmış olan, çözümü boş olan, takip tarihi geçmiş olan

Kurallar:

- Aynı filtre içindeki seçimler "veya", farklı filtreler "ve" ile birleşir. Örnek: ATA 21 veya 36, ve A330, ve Açık.
- Etkin filtreler çip olarak üstte kalır, tek dokunuşla kaldırılır; "Tümünü temizle" her zaman görünür.
- Filtre seçeneklerinde yalnızca notlarda gerçekten bulunan değerler ve yanlarında sayıları görünür (ör. "ATA 21 (12)"). Sonuçsuz bir seçim yapılamaz.
- Son seçilen filtre ve gruplama, modüle tekrar girildiğinde korunur.

### Kayıtlı filtreler

Sık kullanılan bir filtre birleşimi isimle kaydedilir ve Notlar ekranının üstünde kısayol olur. Hazır gelen üç kayıtlı filtre:

- **Açık arızalar:** Durum = Açık veya İzleniyor
- **Takibi gelenler:** takip tarihi bugün ya da geçmiş
- **Çözümü eksik:** tür Arıza, çözüm boş

### Sıralama

Son güncellenen (varsayılan), oluşturma tarihi, takip tarihi, ATA sırası. Sabitlenen notlar her sıralamada en üstte kalır.

## Arama

Modülün asıl sınavı burada. Teknisyen altı ay sonra bir arıza mesajının yarısını, bir parça numarasını ya da "pack" gibi tek bir kelimeyi hatırlar. Arama bu parçalı hafızayla çalışmalı.

### Ne aranır

Başlık, belirti, neden, çözüm, arıza mesajları, referanslar, parça numaraları, etiketler, tescil, istasyon ve ATA chapter adı. Fotoğrafların içi aranmaz.

### Nasıl eşleşir

- **Türkçe karakterlere duyarsız:** "sogutma" yazılınca "soğutma" bulunur; ı/i, ş/s, ğ/g, ç/c, ö/o, ü/u eşit sayılır. Büyük/küçük harf fark etmez.
- **Kelime başı:** "hydr" yazılınca "hydraulic" bulunur.
- **Kodlar ve numaralar normalize edilir:** tire, boşluk ve nokta yok sayılır. "21-51-51", "215151" ve "21.51.51" aynı şey; "3291578-4" ile "3291578 4" aynı şey.
- **Birden fazla kelime:** tümü geçmeli. "pack fault a330" yazılınca üçünü içeren notlar gelir.
- **Tam ifade:** tırnak içinde yazılırsa ("AIR PACK 1 FAULT") birebir aranır.
- **Yazım hatası toleranslı:** sonuç çıkmazsa tek harf farklı eşleşmeler "Bunu mu demek istedin?" diye önerilir.

### Sonuçlar nasıl görünür

- Sonuçlar ilgiye göre sıralanır: başlıkta ya da arıza mesajında geçen eşleşme, çözüm metninde geçenden önce gelir; eşitlikte yeni not öne geçer.
- Her sonuçta eşleşen kısım vurgulanır ve hangi alanda bulunduğu yazılır (ör. "Çözüm: …sense line sıkıştırıldı…").
- Arama yazılırken sonuçlar anlık güncellenir; 1.000 notta bile gecikme hissedilmemeli.
- Arama ve filtre birlikte çalışır: "pack" + ATA 21 + A330.

### Aramayı kolaylaştıranlar

- **Son aramalar:** arama kutusuna dokununca son 10 arama listelenir.
- **Öneriler:** yazmaya başlayınca notlarda geçen arıza mesajları, etiketler ve parça numaraları önerilir.
- **Her yerden erişim:** Follow-Up içindeki her ekranın üstünde arama simgesi var.
- **Not yazarken benzer notlar:** yeni not eklenirken başlık ya da arıza mesajı mevcut bir notla eşleşirse "Benzer 2 not var" uyarısı çıkar. Teknisyen aynı arızayı ikinci kez yazmak yerine eski nota ekleme yapabilir; tekrarlayan arıza böylece görünür hale gelir.

### Teknik not

Bu arama, cihazdaki veritabanının tam metin arama özelliğiyle (SQLite FTS5) yapılır ve tamamen çevrimdışı çalışır. Normalizasyon (Türkçe karakterler, kod içindeki tire ve boşluklar) not kaydedilirken ayrı bir arama sütununa yazılır; kullanıcının gördüğü metin değişmez.

## Hızlı not alma ve takip

### Hızlı not

Not alma sürtünmeliyse teknisyen not almaz. Bu yüzden not ekranları iki modda çalışır:

- **Hızlı not (varsayılan):** tek ekranda başlık, arıza mesajı, ATA, uçak tipi ve tek bir "Not" kutusu. Kaydet. Hedef 30 saniye.
- **Detaylı not:** "Detay ekle" ile belirti, neden, çözüm, referans, parça numarası, fotoğraf ve takip alanları açılır. Hızlı notta yazılan metin "Belirti" alanına taşınır.

Sürtünmeyi azaltan ayrıntılar:

- Uçak tipi, istasyon ve ATA için son kullanılan değerler çip olarak önerilir (İş Kaydet ekranındaki gibi).
- Arıza mesajı yazılırken daha önce girilen mesajlar önerilir.
- Taslak otomatik kaydedilir; uygulama kapanırsa not kaybolmaz.
- Fotoğraf kamera ya da galeriden eklenir; ileride AI taraması hazır olunca ATL fotoğrafından not taslağı oluşturma da buraya bağlanabilir.

### Başka yerlerden not oluşturma

- Logbook ve Experience kaydının detay ekranında **"Follow-Up notu oluştur"** butonu: ATA, uçak tipi, tescil, istasyon ve tarih nota hazır gelir, iki kayıt birbirine bağlanır.
- Ana sayfadaki Follow-Up kartında doğrudan **"+ Not"** butonu.

### Takip

"Follow-Up" adının karşılığı bu bölüm: bir arıza çözülene kadar takipte kalır.

- **Durumlar:** Açık (henüz çözülmedi) → İzleniyor (iş yapıldı, tekrar edip etmediği bekleniyor) → Çözüldü. Durum değişikliği tek dokunuşla, listedeki kartı kaydırarak da yapılabilir.
- **Zaman çizelgesi:** Bir nota sonradan eklenen her güncelleme tarihle birlikte notun altında sıralanır (ör. "15.11: tekrar etti, valve değiştirildi"). Arızanın hikâyesi tek yerde kalır.
- **Hatırlatıcı:** Takip tarihi verilirse o gün yerel bildirim gelir: "TC-DMB pack 1 arızası tekrar etti mi?" Bildirimden üç hızlı işlem: Çözüldü, 3 gün ertele, Notu aç.
- **Takip sekmesi:** Açık ve izlenen notlar takip tarihine göre sıralı; tarihi geçmiş olanlar üstte ve işaretli.
- **Ana sayfa kartı:** "24 not · 3 takipte" gibi bir özet; takibi gelen not varsa kartta görünür.

### Dışa aktarma

- Tek bir not metin olarak paylaşılabilir (WhatsApp, e-posta) ya da PDF olarak indirilebilir.
- Filtrelenmiş bir liste PDF ya da Excel olarak dışa aktarılabilir; tip eğitimine hazırlık notu olarak kullanılabilir.
- Dışa aktarırken "tescilleri gizle" seçeneği vardır.

## Fazlar ve başarı kriterleri

Altı faz. Her faz kendi başına çalışan bir sürüm bırakır; sırayla yap ve her fazın sonunda kriteri kontrol et.

### Faz 1 — Veri katmanı

- Not tablosu ve yan tablolar: arıza mesajları, referanslar, parça numaraları, etiketler, fotoğraflar, zaman çizelgesi güncellemeleri, kayıt bağlantıları.
- Mevcut veritabanına göç (migration) ekle; mevcut Logbook ve Experience verisi etkilenmemeli.
- Tam metin arama tablosu ve normalize edilmiş arama sütunu (Arama bölümündeki kurallarla).
- Fotoğraflar uygulama klasöründe, sıkıştırılmış (uzun kenar 1600 px).
- Yedekleme ve geri yükleme yeni tabloları ve fotoğrafları kapsasın.
- **Başarı kriteri:** Eski sürümden güncellenen cihazda tüm kayıtlar yerinde. 1.000 test notu üretilip yedeklenip başka cihaza geri yüklendiğinde notlar, fotoğraflar ve bağlantılar eksiksiz.

### Faz 2 — Not ekleme ve detay

- Ana sayfa kartı, Hızlı not ve Detaylı not ekranları, not detay ekranı, düzenleme ve silme (silmede onay ve 5 saniyelik "geri al").
- Son kullanılan değer çipleri, otomatik taslak.
- **Başarı kriteri:** Başlık + arıza mesajı + ATA + uçak tipiyle bir not 30 saniyenin altında kaydediliyor. Uygulama not yazarken kapatılıp açılınca taslak geri geliyor.

### Faz 3 — Liste, bölümler ve filtreler

- Notlar sekmesi (kart görünümü: başlık, arıza mesajı, çözümün ilk satırı, ATA, tip, durum).
- Bölümler sekmesi, beş gruplama türü.
- Filtre çipleri, sayılı seçenekler, kayıtlı filtreler, sıralama, sabitleme.
- **Başarı kriteri:** 1.000 notluk test verisinde "ATA 21 veya 36, A330, Açık" filtresi doğru sonuç veriyor ve liste 1 saniyenin altında geliyor. Sonuçsuz bir filtre seçeneği görünmüyor.

### Faz 4 — Arama

- Ara sekmesi, anlık sonuç, vurgulama, alan etiketi, ilgi sıralaması.
- Son aramalar, öneriler, yazım hatası önerisi.
- Yeni not eklerken benzer not uyarısı.
- **Başarı kriteri:** Test listesi geçiyor: "sogutma" → "soğutma" notunu buluyor; "215151" → "AMM 21-51-51" geçen notu buluyor; "3291578 4" → "P/N 3291578-4" notunu buluyor; "hydr" → "hydraulic" geçen notları buluyor; ""AIR PACK 1 FAULT"" yalnızca birebir eşleşmeyi getiriyor. 1.000 notta her tuş vuruşunda sonuç 200 ms'nin altında.

### Faz 5 — Takip

- Durum geçişleri, kaydırarak durum değiştirme, zaman çizelgesi.
- Takip sekmesi, yerel bildirim ve bildirimden hızlı işlemler.
- Logbook ve Experience kaydından "Follow-Up notu oluştur", iki yönlü bağlantı.
- **Başarı kriteri:** Takip tarihi yarına ayarlanan not için bildirim geliyor; "3 gün ertele" tarihi güncelliyor. Telefon yeniden başlatıldıktan sonra da bildirim kaybolmuyor. Experience kaydından oluşturulan notta ATA, tip, tescil ve tarih hazır geliyor.

### Faz 6 — Dışa aktarma ve cila

- Tek not paylaşımı (metin, PDF), liste dışa aktarma (PDF, Excel), tescil gizleme.
- Türkçe ve İngilizce metinler, boş durum ekranları ("Henüz not yok — ilk arıza notunu ekle").
- Tasarım sistemine uyum: Follow-Up modül rengi, ikon, kart bileşenleri.
- **Başarı kriteri:** Filtrelenmiş 50 notluk liste PDF olarak dışa aktarılıyor ve okunabiliyor. "Tescilleri gizle" seçiliyken çıktıda hiçbir tescil yok. Uygulama İngilizce'ye alındığında Follow-Up ekranlarında Türkçe metin kalmıyor.

## Açık kararlar

Raporda bu konularda bir varsayım yaptım; farklı istiyorsan Faz 1'den önce değiştirmek en ucuzu.

| Karar | Rapordaki varsayım | Alternatif |
| --- | --- | --- |
| Modülün adı | "Follow-Up" her iki dilde | Türkçede "Arıza Defteri" ya da "Takip" |
| Modül rengi | Kehribar (ör. #FBBF24 metin, koyu kehribar zemin); Logbook mavi, Experience yeşil | Turkuaz ya da mor |
| Not türleri | Arıza, İpucu, Prosedür, Bilgi | Yalnızca Arıza |
| Fotoğraf sınırı | Not başına 5 | Sınırsız (yedek boyutu büyür) |
| B1/B2 ayrımı | Notlar lisans kategorisinden bağımsız, ortak | B1 ve B2 için ayrı not defteri |
| Pro sürüm | Follow-Up tamamen ücretsiz | Not sayısı sınırı, dışa aktarma ya da fotoğraf Pro'da |

Sonraki adım olarak ekran tasarımlarını (ana sayfa kartı, Hızlı not, Notlar listesi, Ara, not detayı) uygulamanın mevcut temasında çizebilirim.
