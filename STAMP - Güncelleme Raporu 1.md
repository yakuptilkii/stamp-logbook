# STAMP — Güncelleme Raporu 1: Experience modülü ve yeni akış

Nov 8, 2026 · @Yakup

## 1. Özet

Bu güncelleme, temel rapora göre geliştirilmiş ve çalışan uygulamaya **ikinci bir ana görev** ekler: Logbook doldurmanın yanında **Experience (deneyim) kaydı**. Uygulamanın adı kesinleşir ve açılış akışı yeniden düzenlenir. Mevcut Logbook modülü olduğu gibi kalır.

### Ne değişiyor

| Alan | Şu an | Güncellemeden sonra |
| --- | --- | --- |
| Ad | logbook (çalışma adı) | **STAMP - Logbook Takibi** / **STAMP - Logbook Tracker**, kısa ad **STAMP** |
| Dil | Türkçe | Türkçe + İngilizce |
| İlk açılış | Karşılama → defter seçimi → ad soyad → İş Ekle | Hoş geldin → lisans kategorisi (B1/B2) → **Ana sayfa** |
| Sonraki açılışlar | İş Ekle ekranı | **Ana sayfa** (üç kutu) |
| Modüller | Sadece Logbook | **Logbook** + **Experience** + **OJT Logbook** (kapalı, “yakında”) |
| İş girişi | Katalogdan seç + elle detay | Experience'ta elle giriş ve **task card tarama** |
| Fotoğraf | Kayda isteğe bağlı foto | Taranan görsel item'a otomatik eklenir; **item galerisi** |

### Kararlar

1. Uygulamanın iki ana görevi var: **Logbook doldurma** ve **Experience kaydetme**. İkisi ayrı modül; ana sayfadan aralarında geçilir.
2. Ana sayfadaki kutular bir seçim değil, modüllere giriş kapısıdır; kullanıcı her açılışta ana sayfayı görür.
3. OJT Logbook kutusu görünür ama kapalıdır (“Yakında”).
4. Experience'ın iş ekleme altyapısı, Logbook'taki “Listede olmayan bir iş ekle” (ek iş) altyapısı geliştirilerek kurulur.
5. Experience'ta da alt menüde dört sekme olur: **İş Ekle, Takip, Kayıtlarım, Çıktı**.
6. Tarama: görselden alanları doldurur, bulamadıklarını boş bırakır; kullanıcı düzeltip onaylar. Teknik çözüm Bölüm 6'da.
7. Tüm uygulamaya İngilizce dil desteği eklenir.
8. Experience'ta sadece **ATA chapter, açıklama ve tarih** zorunlu; diğer alanları boş olan item'lar “Eksik” rozetiyle işaretlenir.
9. B2 seçen kullanıcıda Logbook kutusu **“Yakında”** görünür; B2 Logbook'un yazılım altyapısı arka planda hazır tutulur (Bölüm 4.1).
10. **Logbook → Experience eşlemesi:** Ayarlar'daki anahtar açıksa Logbook'a eklenen işler otomatik olarak Experience'a da eklenir. Ters yön (Experience → Logbook) yok (Bölüm 5.4).
11. Akıllı tarama (bulut) eklenirse şimdilik **ücretsiz**.

## 2. Uygulama kimliği

| Öğe | Türkçe | İngilizce |
| --- | --- | --- |
| Mağaza adı | STAMP - Logbook Takibi | STAMP - Logbook Tracker |
| Uygulama adı (ikon altı) | STAMP | STAMP |
| Web adresi | stamplogbook.app | stamplogbook.app |
| Telif satırı | © 2026 STAMP. Tüm hakları saklıdır. | © 2026 STAMP. All rights reserved. |
| Modül adları | Logbook, Experience, OJT Logbook | Logbook, Experience, OJT Logbook |

- **Modül adları iki dilde de İngilizce kalır.** “Logbook” gibi “Experience” da teknisyenlerin günlük kullandığı terim. Türkçe arayüzde açıklama satırları Türkçedir.
- **Alan adı:** `stamplogbook.app` henüz alınmadıysa yayından önce alınmalı (SLOT'taki gibi Cloudflare üzerinden). Hoş geldin ekranında adres gösterildiği için, adresin yayın gününde açılıyor olması gerekir; en azından tek sayfalık bir tanıtım.
- **Logo:** Hoş geldin ekranının üstünde “STAMP” logosu. Uygulama ikonuyla aynı kaynak dosyadan (SVG) üretilmeli; ekranda yazı olarak değil, görsel olarak kullanılır.

## 3. İlk açılış

Yeni akış iki ekrandan oluşur ve sadece ilk kurulumda görülür. Mevcut onboarding'deki “ad soyad” adımı kaldırılır; ad, Ayarlar'dan veya ilk Excel çıktısında sorulur.

### 3.1 Hoş geldin ekranı

Yukarıdan aşağıya:

1. **STAMP logosu** (ekranın üst üçte biri, ortalı).
2. **Hoş geldin başlığı** ve altında **tek cümlelik tanıtım**.
3. **Devam et** butonu (alt yarıda, tam genişlik, başparmak erişiminde).
4. **stamplogbook.app** — butonun hemen altında, küçük ve soluk; dokununca tarayıcıda açılır.
5. **Telif satırı** — ekranın en altında, en küçük yazı.

| Metin | Türkçe | İngilizce |
| --- | --- | --- |
| Başlık | STAMP'e hoş geldin | Welcome to STAMP |
| Tanıtım | Yaptığın her işi saniyeler içinde kaydet; logbook'un ve deneyim kaydın hep cebinde. | Log every task in seconds and keep your logbook and experience record in your pocket. |
| Buton | Devam et | Continue |

Dil, telefonun diline göre otomatik seçilir. Ekranın sağ üst köşesinde küçük bir **TR / EN** seçici olur; kullanıcı ilk ekranda dili değiştirebilir.

### 3.2 Lisans kategorisi ekranı

- Üstte başlık, ortada **iki büyük kutu** (B1 ve B2), en altta kısa bir açıklama.
- Kutuya dokunmak seçimi yapar ve doğrudan ana sayfaya geçirir; ayrıca “Onayla” butonu yoktur.
- Seçim sonradan **Ayarlar → Lisans kategorisi**'nden değiştirilebilir; mevcut defter mantığı (B1 ve B2 kayıtları ayrı tutulur, silinmez) aynen geçerlidir.

| Metin | Türkçe | İngilizce |
| --- | --- | --- |
| Başlık | Lisans kategorini seç | Choose your licence category |
| B1 kutusu | **B1** — Mekanik: gövde, motor ve sistemler | **B1** — Mechanical: airframe, engines and systems |
| B2 kutusu | **B2** — Avionik: elektrik ve aviyonik sistemler | **B2** — Avionics: electrical and avionic systems |
| Alt not | B1 ve B2 lisanslarının doldurması gereken logbook'lar farklıdır. Seçimine göre doğru iş listesini hazırlıyoruz. Bunu sonra Ayarlar'dan değiştirebilirsin. | B1 and B2 licences require different logbooks. We prepare the right task list for your choice. You can change it later in Settings. |

### 3.3 Açılış kuralı

- Hoş geldin ve kategori ekranları tamamlanınca bir bayrak kaydedilir (`onboarding_done = true`).
- Bundan sonra uygulama her açılışta **doğrudan ana sayfa** ile açılır.
- Mevcut kullanıcılar (güncellemeyle gelenler) için: daha önce defter seçmişlerse kategori o seçimden alınır, hoş geldin ekranı gösterilmez, doğrudan ana sayfa açılır.

✅ *Başarı kriteri:* Yeni kurulumda hoş geldin → kategori → ana sayfa 10 saniyenin altında tamamlanıyor; uygulama kapatılıp açılınca doğrudan ana sayfa geliyor; mevcut kullanıcı güncellemeden sonra hiçbir kaydını kaybetmeden ana sayfaya düşüyor.

## 4. Ana sayfa

Ana sayfa uygulamanın yeni merkezi: onboarding'den sonra ve her açılışta ilk görülen ekran. Kutular bir seçim değil; her biri bir modüle giriş kapısı.

### 4.1 Düzen

- **Üst çubuk:** solda küçük STAMP logosu, sağda Ayarlar dişlisi, ortada seçili kategori rozeti (B1 / B2).
- **Üç büyük kutu**, alt alta ve tam genişlikte. Her kutuda başlık, kısa not ve tek satırlık durum bilgisi:

| Kutu | Not (TR) | Not (EN) | Durum satırı |
| --- | --- | --- | --- |
| **Logbook** | B1.1 lisansı için | For B1.1 licence | `%53 · 234 / 441 iş` (mevcut ilerleme verisinden) |
| **Experience** | Yaptığın tüm işleri kaydet | Record every task you do | `128 item · son: 07.11.2026` |
| **OJT Logbook** | OJT eğitimi için | For OJT training | **Yakında** rozeti |

- **Kategori B2 ise** Logbook kutusunun notu “B2 lisansı için” olur ve kutu **“Yakında”** durumundadır; dokununca “B2 Logbook yakında geliyor” bildirimi çıkar. **Experience her iki kategoride de tam çalışır**; B2 kullanıcısı B2 listesi gelmeden önce de uygulamayı kullanabilir.
- **B2 altyapısı arka planda hazır:** B2 için B1'le aynı kod yolu kullanılır (defter oluşturma, kayıt, ilerleme, iki Excel çıktısı, “ortak işleri taşı” alanı). Uygulamaya bir `catalog_b2_v0.json` test kataloğu konur ve B2 akışı bu katalogla testlerde uçtan uca çalıştırılır. Kutu, `b2_logbook_enabled = false` bayrağıyla kapalı tutulur. Gerçek B2 listesi geldiğinde sadece katalog dosyası değiştirilir ve bayrak açılır; kod değişikliği gerekmez (uygulama sunucusuz olduğu için bu bir sürüm güncellemesiyle yayınlanır).
- **OJT Logbook kutusu:** soluk görünür, dokununca açılmaz; kısa bir bildirim çıkar: “OJT Logbook yakında geliyor.”

### 4.2 Modüller arası gezinme

| Hareket | Sonuç |
| --- | --- |
| Ana sayfada kutuya dokun | Modül açılır, kendi alt menüsüyle (4 sekme) |
| Modül içinde sol üstteki ev simgesi | Ana sayfaya döner |
| Modülün ilk sekmesindeyken Android geri tuşu | Ana sayfaya döner |
| Ana sayfada Android geri tuşu | Uygulamadan çıkar |
| Modüle tekrar girmek | Uygulama açık kaldığı sürece son kalan sekmeye döner |

- **Ayarlar** artık global: ana sayfadan açılır ve iki modülü birlikte kapsar (profil, lisans kategorisi, dil, tema, yedekleme, hakkında). Modüllerin içindeki ayarlar kısayolu varsa aynı ekrana gider.
- Modüllerin üst çubuğunda modül adı yazar (“Logbook” / “Experience”); kullanıcı hangi modülde olduğunu her an bilir.

✅ *Başarı kriteri:* Ana sayfadan her modüle tek dokunuşla girilip tek dokunuşla dönülüyor; Logbook kutusundaki yüzde, Logbook modülündeki ilerleme ekranıyla aynı; OJT kutusu hiçbir durumda modül açmıyor.

## 5. Experience modülü

Experience, teknisyenin yaptığı **her işi** — bir listeye bağlı olmadan — kaydettiği kişisel deneyim kaydıdır. Logbook “sınırlı listeyi doldur” der; Experience “yaptığın her şeyi biriktir, sonra bul ve dışa aktar” der.

### 5.1 Logbook ile farkı

|  | Logbook | Experience |
| --- | --- | --- |
| İş listesi | Sabit katalog (B1: 441 iş) | Yok; her item serbest |
| İş seçimi | Chapter → iş seç | Chapter ve açıklama elle ya da taramayla |
| Aynı iş birden çok kez | Biri aktif, diğerleri pasif | Her item ayrı kayıt; aktif/pasif yok |
| Hedef | Doluluk yüzdesi | Yok; sayım, arama ve dışa aktarım |
| Kategoriye bağlı mı | Evet (B1 / B2 listesi) | Hayır; iki kategoride de aynı çalışır |

### 5.2 Item alanları

Altyapı, Logbook'taki “Listede olmayan bir iş ekle” (ek iş) formunun genişletilmiş halidir (bkz. Bölüm 7).

| Alan | Giriş | Kural |
| --- | --- | --- |
| ATA Chapter | Seçici: tüm ATA chapter'ları (no + ad), “32” yazınca filtrelenir | **Zorunlu** |
| Task description | Çok satırlı metin | **Zorunlu** |
| Tarih | Tarih seçici, varsayılan bugün | **Zorunlu**; gelecek tarih yok |
| Uçak modeli | Son kullanılanlar + serbest metin | Önerilen |
| Uçak tescili | Son kullanılanlar + serbest metin, büyük harf | Önerilen |
| Onaylayıcı | Kayıtlı onaylayıcılar + yeni kişi | Önerilen |
| Location | Son kullanılan kodlar (IST, SAW…) | İsteğe bağlı |
| Bakım kayıt referansı | Task card / iş emri no | İsteğe bağlı |
| Süre (adam/saat) | 0,5 adımlarla | İsteğe bağlı |
| Not | Serbest metin | İsteğe bağlı |
| Görseller | Kamera / galeri; taramada kullanılan görsel otomatik eklenir | En fazla 5 |
| Kaynak | Sistem: Manuel / Tarama / Logbook | Kullanıcı görmez, filtrede kullanılır |

**Neden sadece üç alan zorunlu:** Tarama bazı alanları boş bırakacak. Tüm alanlar zorunlu olursa kullanıcı her taramada kayıt yapmadan takılır. Bunun yerine “Önerilen” alanları boş olan item'lar listede küçük bir **“Eksik”** rozetiyle görünür ve Kayıtlarım'da filtrelenebilir; kullanıcı sonra tamamlar.

### 5.3 Sekmeler

Alt menü Logbook'takiyle aynı düzende dört sekme: **İş Ekle · Takip · Kayıtlarım · Çıktı** (EN: Add · Overview · Records · Export).

#### Sekme 1 — İş Ekle (modülün açılış sekmesi)

- Üstte yan yana **iki büyük buton:**
  - **Manuel ekle** (kalem simgesi) → boş item formu açılır.
  - **Tara** (kamera simgesi) → alttan küçük bir menü: **Kamera** / **Galeriden seç** → tarama → dolu form (Bölüm 6).
- Butonların altında **item listesi**, en yeni en üstte, tarihe göre gruplu (Bugün / Bu hafta / Bu ay / Daha eski).
- Item kartı: ATA chapter çipi, açıklama (2 satır), tarih, tescil, onaylayıcı; varsa görsel küçük resmi ve “Eksik” rozeti.
- Karta dokun → item detayı (görseller, tüm alanlar, Düzenle / Sil). Sola kaydır → sil, 5 saniye “Geri al”.
- Kaydettikten sonra Logbook'taki gibi alt panel: **Aynı detaylarla başka item ekle** (tarih, model, tescil, onaylayıcı, location korunur) / **Tara** / **Bitti**.
- Boş durum: “Henüz item yok. İlk işini ekle ya da bir task card tara.”

#### Sekme 2 — Takip

- Logbook'taki chapter ekranının sayım versiyonu: `32 · Landing Gear · 14 item`. Yüzde yok, çünkü hedef yok.
- Üstte özet: toplam item, item bulunan chapter sayısı, bu ay eklenen, en çok iş yapılan chapter.
- Liste ATA sırasıyla; “Boş chapter'ları gizle” anahtarı varsayılan açık.
- Chapter'a dokun → o chapter'ın item'ları (ör. CH32'de yapılan tüm işler), en yeni en üstte.

#### Sekme 3 — Kayıtlarım (filtreleme)

- Üstte **arama kutusu:** açıklama, referans ve notta arar (Türkçe karakter duyarsız).
- Altında **filtre çipleri**, birden fazlası birlikte kullanılabilir:

| Filtre | Seçenekler |
| --- | --- |
| Uçak modeli | Kayıtlarda geçen modeller (A320, A330, B737…) |
| Tescil | Kayıtlarda geçen tesciller |
| Onaylayıcı | Kayıtlı onaylayıcılar |
| ATA Chapter | Bir veya birden fazla chapter |
| Tarih aralığı | Bu ay, son 3 ay, bu yıl, özel aralık |
| Location | Kayıtlarda geçen kodlar |
| Diğer | Görselli / görselsiz, eksik alanlı, kaynak (manuel / tarama / Logbook) |

- Filtre seçenekleri sadece kayıtlarda gerçekten geçen değerlerden oluşur; boş sonuç veren seçenek gösterilmez.
- Sonuç sayısı her zaman görünür (“37 item”); sıralama: tarih (yeni → eski / eski → yeni), chapter.
- Altta **“Bu sonuçları dışa aktar”** butonu → Çıktı sekmesine filtreyle gider.

#### Sekme 4 — Çıktı

| Bölüm | İçerik |
| --- | --- |
| **Excel** | Tüm item'lar / filtrelenmiş sonuçlar / tarih aralığı. Sıralama: chapter'a göre (chapter başlıklı) veya tarihe göre (düz liste) |
| **Görseller (ZIP)** | Item görsellerini dosya adında tarih + chapter + tescil olacak şekilde paketler |
| **Galeri** | Tüm item görsellerinin ızgarası; chapter ve tarihe göre filtre; görsele dokun → tam ekran → “Item'a git” |
| **Yedek** | Ayarlar'daki yedekleme ekranına kısayol |

Experience Excel'i Logbook'tan bağımsız kendi şablonunu kullanır:

- **Kapak:** profil bilgileri, tarih aralığı, toplam item.
- **Items:** No, ATA Ch., Task Description, Date, Location, A/C Type, Registration, Maintenance Record Ref., Duration, Supervisor (Sign & Stamp).
- **Summary:** chapter başına item sayısı.
- Görseller Excel'e gömülmez (dosya şişer); ayrıca ZIP olarak verilir.
- Dosya adı: `STAMP_Experience_AdSoyad_08112026.xlsx`.

✅ *Başarı kriteri:* Manuel item 30 saniyenin altında ekleniyor; 1.000 item'la liste, Takip ve filtreler gecikmesiz (<200 ms) çalışıyor; filtrelenmiş dışa aktarım tam olarak ekranda görünen item'ları içeriyor; galeri her görselden doğru item'a gidiyor.

### 5.4 Logbook → Experience eşlemesi

Logbook'a girilen her iş gerçekte yapılmış bir iştir; Experience'ta da yer almalı. Kullanıcı aynı işi iki kez girmesin diye bir eşleme ayarı eklenir. Ters yön yoktur: Experience'a girilen işler Logbook'a taşınmaz.

**Ayar:** Ayarlar → **“Logbook kayıtlarını Experience'a da ekle”** (EN: “Also add Logbook records to Experience”). Varsayılan **kapalı**.

**Kurallar:**

| Durum | Davranış |
| --- | --- |
| Ayar açıkken Logbook'a kayıt eklenir | Experience'a bağlı bir item olarak da eklenir. Liste işleri ve ek işler dahil |
| Logbook'ta pasif kayıt | O da eklenir: pasif kayıt da yapılmış bir iştir. Experience'ta aktif/pasif yoktur |
| Logbook kaydı düzenlenir | Bağlı Experience item'ı da güncellenir |
| Bağlı item Experience'ta açılır | Alanlar salt okunur; “Logbook'ta düzenle” butonu Logbook kaydına götürür. Tek doğru kaynak Logbook kaydıdır |
| Logbook kaydı silinir | Bağlı item da silinir (aynı “Geri al” süresiyle) |
| Ayar ilk kez açılır | Soru: “Mevcut 234 Logbook kaydını da Experience'a ekleyeyim mi?” Evet → hepsi bir kerede eklenir; Hayır → sadece bundan sonrakiler |
| Ayar kapatılır | Daha önce eklenen item'lar kalır; yeni Logbook kayıtları artık eklenmez |
| Ayar tekrar açılır | Aradaki dönemin kayıtları için aynı soru sorulur; zaten eklenmiş olanlar tekrar eklenmez |
| Kategori değişir (B1 ↔ B2) | Her iki defterin kayıtları da aynı Experience'a akar |

**Alan eşlemesi:**

| Experience alanı | Logbook'tan kaynağı |
| --- | --- |
| ATA chapter | İşin chapter'ı (ek işte girilen chapter no) |
| Task description | Katalogdaki iş açıklaması (ek işte girilen açıklama) |
| Tarih, Location, Uçak modeli, Tescil, Referans, Onaylayıcı | Aynı alanlar |
| Görseller | Logbook kaydının görselleri; dosya kopyalanmaz, aynı dosyaya bağlanır |
| Kaynak | “Logbook” |

**Görünüm:** Bağlı item'lar listede küçük bir **“Logbook”** rozeti taşır; Kayıtlarım'da kaynak filtresiyle ayrılabilir.

✅ *Başarı kriteri:* Ayar açıkken Logbook'a eklenen her kayıt Experience'ta bir kez görünüyor (tekrar yok); Logbook'taki düzenleme ve silme bağlı item'a yansıyor; ayar kapatılıp açılınca çift kayıt oluşmuyor; 500 geçmiş kayıt tek seferde 5 saniyenin altında aktarılıyor.

## 6. Tarama

**Öneri:** İlk sürümde tarama **tamamen telefonda** çalışsın: Google ML Kit metin tanıma + bizim yazacağımız kural tabanlı bir ayıklayıcı. Bulut yapay zeka, gerçek task card'larla ölçüm yapıldıktan sonra ve sadece kullanıcı izniyle ikinci aşamada eklenebilir.

### 6.1 Kullanıcı akışı

1. **Tara** → **Kamera** veya **Galeriden seç**.
2. Kamerada belge kenarları otomatik algılanır ve görsel düzleştirilip kırpılır (Android'de ML Kit Document Scanner). Galeriden seçilen görselde kullanıcı kırpma ayarlayabilir.
3. Kısa bir “Taranıyor…” göstergesi (hedef: 3 saniyenin altı).
4. **Item formu dolu olarak açılır:**
   - Formun üstünde görselin küçük resmi; dokununca tam ekran ve yakınlaştırma.
   - Taramayla doldurulan alanların yanında küçük bir “tarandı” simgesi.
   - Emin olunmayan alanlar sarı çerçeveli: “Kontrol et”.
   - Bulunamayan alanlar boş.
5. Kullanıcı düzeltir ya da olduğu gibi **Kaydet**'e basar. Görsel otomatik olarak item'ın görsellerine eklenir.
6. Vazgeçerse hiçbir şey kaydedilmez, görsel silinir.

**Temel kural: yanlış doldurmak, boş bırakmaktan kötüdür.** Kullanıcı boş alanı fark eder, ama yanlış tescili fark etmeyebilir. Ayıklayıcı sadece emin olduğu alanı doldurur.

### 6.2 Görselde neyi, nasıl arayacağız

| Alan | Nasıl bulunur | Beklenen başarı |
| --- | --- | --- |
| Tescil | Etiket (A/C REG, REGISTRATION, TAIL) yanındaki değer veya `TC-XXX` kalıbı | Yüksek |
| Tarih | Etiket (DATE) + tarih kalıpları (07.11.2026, 07/11/26, 07NOV26) | Yüksek |
| Uçak modeli | Bilinen tip listesi (A320, A330, B737, B777, ATR72, E190…) ile eşleşme | Yüksek |
| ATA chapter | `32-41-00` gibi ATA kalıbı → ilk iki hane; etiket (ATA, CHAPTER) | Orta |
| Bakım kayıt referansı | Etiket (W/O, WO, TASK CARD, TC NO, JOB NO) yanındaki değer | Orta |
| Task description | Başlık etiketinin (DESCRIPTION, TASK TITLE) altındaki ilk satırlar | Orta / düşük |
| Location | Bilinen meydan kodları (IST, SAW, ESB…) | Orta |
| Onaylayıcı | Genelde el yazısı ve kaşe | Düşük; çoğunlukla boş kalır |

Task card biçimleri kurumdan kuruma değişir. Ayıklayıcı, örnekler toplandıkça eklenen **biçim profilleriyle** çalışır: önce görselin hangi biçime ait olduğunu tanır, sonra o biçimin etiket kurallarını uygular. Tanımazsa genel kurallarla devam eder.

### 6.3 Teknik seçenekler

| Seçenek | Doğruluk | Maliyet | İnternet | Gizlilik | Geliştirme |
| --- | --- | --- | --- | --- | --- |
| **A. Telefonda OCR + kural tabanlı ayıklayıcı** (ML Kit Text Recognition v2) | Basılı metinde iyi; el yazısında zayıf; biçime bağımlı | Ücretsiz | Gerekmez | Görsel telefondan çıkmaz | Orta: ayıklayıcıyı biz yazarız |
| **B. Bulut görsel yapay zeka** (görseli büyük bir modele gönderip JSON almak) | En yüksek; her biçimi ve kısmen el yazısını anlar | Tarama başına ücret | Gerekir | Kurum belgesi dışarı gönderilir | Düşük kod, ama sunucu gerekir (API anahtarı uygulamaya konamaz) |
| **C. Telefonda küçük yapay zeka modeli** | Orta | Ücretsiz | Gerekmez | İyi | Yüksek; birçok cihazda çalışmaz, uygulama boyutu büyür |
| **D. Hibrit:** telefonda OCR, sonra **sadece metni** kullanıcı izniyle buluttaki modele ayıklatmak | Yüksek | B'den düşük (görsel değil metin gider) | Sadece bulut adımında | Görsel telefonda kalır, metin gider | Orta: A + küçük bir sunucu |

### 6.4 Önerilen yol

**Aşama 1 — A seçeneği (ilk sürüm):**

- Flutter paketleri: `google_mlkit_text_recognition` (metin tanıma, Android ve iOS) ve Android'de `google_mlkit_document_scanner` (kenar algılama ve kırpma).
- Ayıklayıcı ayrı bir Dart modülü: girdi OCR metni ve satır konumları, çıktı alan + güven değerleri. Arayüzden bağımsız, birim testli.
- Neden başlangıç bu: uygulama sunucusuz ve ücretsiz; hangarda internet her zaman yok; task card kurum belgesi olduğu için görselin telefondan çıkmaması en güvenlisi.

**Aşama 2 — D seçeneği (gerekirse):** Aşama 1'in ölçümünde başarı hedefin altında kalırsa “Akıllı tarama” eklenir:

- Telefondaki OCR metni, kullanıcı izin verirse küçük bir sunucu üzerinden (ör. Cloudflare Worker; SLOT'un sitesi de Cloudflare'de) bir yapay zeka modeline gönderilir ve alanlar JSON olarak geri alınır.
- API anahtarı sadece sunucuda durur; cihaz başına günlük tarama limiti konur.
- Görselin kendisi gönderilmez.
- Karar: şimdilik ücretsiz.

### 6.5 Gizlilik

- Varsayılan: görsel ve metin telefondan çıkmaz.
- Görseller sadece uygulamanın kendi klasöründe saklanır, telefon galerisine kopyalanmaz.
- Akıllı tarama gelirse: ilk kullanımda açık bir izin ekranı (“Task card metni işlenmek üzere sunucumuza gönderilir, saklanmaz”) ve Ayarlar'da kapatma anahtarı.

### 6.6 Test seti ve ölçüm

- 20–30 gerçek task card fotoğrafı, mümkün olduğunca farklı kurum ve biçimlerden, kişisel bilgileri kapatılmış.
- Her fotoğraf için doğru cevap tablosu (tescil, tarih, tip, chapter, referans, açıklama).
- Ayıklayıcı her değişiklikte bu sete karşı otomatik test edilir; alan bazında doğru / yanlış / boş sayılır.

✅ *Başarı kriteri (Aşama 1):* Test setinde tescil ve tarih %90, uçak modeli %85, ATA chapter %70, açıklamanın ilk satırı %70 doğru dolduruluyor; **yanlış doldurma oranı her alanda %5'in altında**; orta seviye bir Android telefonda görselden dolu forma 3 saniyenin altında geçiliyor; internet kapalıyken çalışıyor.

## 7. Ortak altyapı ve veri modeli

### 7.1 Ortak iş formu

Logbook'taki “Listede olmayan bir iş ekle” formu tek bir yeniden kullanılabilir bileşene dönüştürülür (ör. `FreeTaskForm`). Bileşen bir ayar nesnesiyle çalışır: hangi alanlar görünür, hangileri zorunlu, tarama butonu var mı, kaydedince nereye yazılır.

| Kullanıldığı yer | Alanlar | Tarama | Kaydedildiği yer |
| --- | --- | --- | --- |
| Logbook → Ek iş | Mevcut ek iş alanları (değişmez) | Yok (sonra açılabilir) | ExtraTask |
| Experience → Item | Bölüm 5.2'deki alanlar | Var | ExperienceItem |

Böylece Experience için yapılan iyileştirmeler (tarama, görsel, son kullanılan değerler) ileride tek ayarla Logbook ek işlerine de açılabilir.

### 7.2 Veri modeli değişiklikleri

| Tablo | Değişiklik | Alanlar / not |
| --- | --- | --- |
| **ExperienceItem** | Yeni | id, ata\_chapter, description, date, ac\_type, registration, supervisor\_id, location, record\_ref, duration\_h, note, source (manual / scan / logbook), logbook\_entry\_id ve logbook\_extra\_id (bağlı Logbook kaydı, boş olabilir, tekil), scan\_fields (hangi alanların taramayla dolduğu ve güven değerleri, JSON), created\_at, updated\_at |
| **Photo** | Genişletilir (mevcut EntryPhoto) | id, owner\_type (entry / extra\_task / experience\_item), owner\_id, path, order, from\_scan. Mevcut fotoğraflar owner\_type ile taşınır |
| **Supervisor**, **Lookup** | Ortak kullanılır | Logbook ve Experience aynı onaylayıcı ve tescil/tip/location listelerini paylaşır; bir modülde eklenen diğerinde de önerilir |
| **AtaChapter** | Yeni (sabit veri) | Tüm standart ATA chapter'ları (no + İngilizce ad), uygulamayla gelen JSON. Experience'ın chapter seçicisi ve Takip ekranı bunu kullanır |
| **Settings** | Genişletilir | onboarding\_done, license\_category (B1 / B2), language (system / tr / en), logbook\_to\_experience (açık / kapalı), b2\_logbook\_enabled, smart\_scan\_enabled (ileride) |

- **Experience kategoriye bağlı değildir:** ExperienceItem'da logbook\_id veya kategori alanı yok. Kullanıcı B1'den B2'ye geçse de Experience kayıtları aynı kalır.
- **İndeksler:** date, ata\_chapter, ac\_type, registration, supervisor\_id (Kayıtlarım filtreleri için).
- **Silme:** item silindiğinde görsel dosyaları da silinir; “Geri al” süresi dolana kadar silme ertelenir.

### 7.3 Geçiş (migration)

- Veritabanı şema sürümü artırılır; yeni tablolar eklenir, mevcut tablolar sadece genişletilir. **Hiçbir mevcut kayıt silinmez veya yeniden yazılmaz.**
- EntryPhoto → Photo taşıması tek seferlik ve test edilir.
- Mevcut kullanıcının seçili defteri `license_category` olarak alınır ve `onboarding_done = true` yapılır (Bölüm 3.3).
- Geçiş, mevcut sürümden alınmış gerçek bir veritabanı kopyasıyla test edilir.

### 7.4 Yedekleme

- Yedek `.zip` dosyasına ExperienceItem kayıtları ve görselleri de eklenir.
- Eski sürümle alınmış yedekler yeni sürüme sorunsuz geri yüklenir (Experience boş gelir).

✅ *Başarı kriteri:* Mevcut sürümden güncelleyen kullanıcının tüm Logbook kayıtları, ek işleri ve fotoğrafları eksiksiz duruyor; Experience dahil yedek al → uygulamayı sil → geri yükle döngüsü tüm kayıt ve görselleri getiriyor; eski yedek yeni sürüme yükleniyor.

## 8. İngilizce dil desteği

Tüm uygulama Türkçe ve İngilizce çalışır. İlk iş, mevcut arayüzdeki tüm Türkçe metinleri dil dosyalarına taşımaktır; yeni ekranlar (hoş geldin, kategori, ana sayfa, Experience) baştan dil dosyalarıyla yazılır.

### 8.1 Yapı

- Flutter'ın yerleşik yerelleştirmesi (`flutter_localizations` + gen-l10n), `app_tr.arb` ve `app_en.arb`.
- Kodda sabit yazılmış kullanıcı metni kalmaz; tek kural: her metin ARB'den gelir.
- Dil seçimi: varsayılan telefonun dili (Türkçe dışındaki her dilde İngilizce). Hoş geldin ekranındaki TR / EN seçici ve **Ayarlar → Dil** (Sistem / Türkçe / English). Değişiklik uygulamayı yeniden başlatmadan uygulanır.

### 8.2 Neler çevrilir, neler çevrilmez

| Çevrilir | Çevrilmez |
| --- | --- |
| Tüm ekran metinleri, butonlar, uyarılar, boş durum metinleri | Katalogdaki iş açıklamaları (zaten İngilizce) |
| Mağaza adı, açıklaması ve ekran görüntüleri | ATA chapter adları (İngilizce, sektör standardı) |
| Hoş geldin, kategori ve ana sayfa metinleri (Bölüm 3 ve 4'teki tablolar) | Kullanıcının girdiği veriler |
|  | Modül adları: Logbook, Experience, OJT Logbook |
|  | Excel çıktıları (sütun başlıkları her iki dilde de İngilizce; resmi belgelerin dili) |

### 8.3 Biçimler ve dikkat edilecekler

- **Tarih:** iki dilde de gün önce (`08.11.2026` / `08/11/2026`). Havacılıkta gün-ay sırası standart; ABD biçimi (ay önce) kullanılmaz. Excel'de değişmeden `DD/MM/YY`.
- **Ondalık:** süre alanında Türkçede `1,5`, İngilizcede `1.5`; veritabanında sayı olarak saklanır.
- **Büyük harf:** Dart'ın `toUpperCase()` fonksiyonu dilden bağımsızdır (i → I). Tescil ve kodlar için doğru; ama kişi adları otomatik büyük harfe çevrilmemeli (“yiğit” → “YIĞIT” olur, doğrusu “YİĞİT”).
- **Arama:** mevcut Türkçe karakter normalleştirmesi her iki dilde de çalışmaya devam eder.
- **Uzunluk:** Türkçe metinler genelde daha uzun; butonlar ve kutular Türkçe metinle test edilir.

✅ *Başarı kriteri:* Kodda sabit kullanıcı metni kalmadı (otomatik kontrolle); dil Ayarlar'dan değiştirilince tüm ekranlar yeniden başlatmadan değişiyor; iki dilde de hiçbir buton ya da kutuda metin taşmıyor; Play Store'da TR ve EN listeleri hazır.

## 9. Logbook tarafına etkiler

Logbook modülünün işleyişi değişmez. Sadece çevresindeki iskelet değişir.

**Değişmeyenler:** katalog ve iş listesi, iş ekleme akışı, aktif/pasif kuralı, İlerleme, Kayıtlarım, ek işler, “Deftere Dönüştür” ve “Yapılan İşleri İndir” çıktıları, Excel şablonu.

**Küçük değişiklikler:**

| Konu | Bugün | Güncellemeden sonra |
| --- | --- | --- |
| Uygulama açılışı | Logbook → İş Ekle | Ana sayfa; Logbook kutusundan girince yine İş Ekle sekmesi |
| Üst çubuk | Defter rozeti | Ev simgesi + “Logbook” başlığı + kategori rozeti |
| Ayarlar | Logbook içinde | Global; ana sayfadan açılır. “Defter değiştir” → “Lisans kategorisi” |
| Ad soyad | Onboarding'de soruluyor | Onboarding'den kalkar; ilk Excel çıktısında ad yoksa “Defterde adın yazsın mı?” diye sorulur |
| Onaylayıcı ve son kullanılan listeler | Sadece Logbook | Experience ile ortak |
| Fotoğraflar | EntryPhoto tablosu | Ortak Photo tablosu (taşıma ile) |
| Ek iş formu | Kendi formu | Ortak `FreeTaskForm` bileşeni, aynı alanlarla |
| Metinler | Kodda Türkçe | ARB dosyalarında, TR + EN |

**Eşleme açıkken:** Logbook'ta kayıt ekleme, düzenleme ve silme işlemleri bağlı Experience item'ını da günceller (Bölüm 5.4). Logbook ekranlarında görünür bir değişiklik olmaz; sadece kaydetme onayında küçük bir not: “Experience'a da eklendi.”

✅ *Başarı kriteri:* Logbook'taki tüm akışlar güncelleme öncesiyle aynı davranıyor; aynı veriden üretilen iki Excel çıktısı güncelleme öncesiyle aynı içerikte; mevcut testler geçiyor.

## 10. Yol haritası

Altyapı önce, çünkü dil dosyaları, veritabanı geçişi ve ortak form sonraki her fazın zemini. Tarama için **test seti toplama işi Faz U1 ile aynı gün başlamalı**; en uzun süren ve bize bağlı olmayan iş o.

**Faz U1 — Altyapı**

1. Mevcut tüm metinleri `app_tr.arb`'ye taşı, `app_en.arb`'yi doldur.
2. Veritabanı geçişi: ExperienceItem, Photo, AtaChapter, Settings alanları.
3. Ek iş formunu `FreeTaskForm` bileşenine dönüştür.
4. Ayarlar'ı global yap.
5. B2 altyapısı: `catalog_b2_v0.json` test kataloğu ve `b2_logbook_enabled` bayrağı.

✅ *Başarı kriteri:* Logbook regresyonu yok (Bölüm 9); gerçek veritabanı kopyasıyla geçiş kayıpsız; kodda sabit metin kalmadı; dil Ayarlar'dan değişiyor; B2 test kataloğuyla defter, ilerleme ve iki Excel çıktısı testlerde uçtan uca çalışıyor.

**Faz U2 — Hoş geldin, kategori, ana sayfa**

1. Hoş geldin ve lisans kategorisi ekranları, açılış bayrağı.
2. Ana sayfa, üç kutu ve durum satırları.
3. Modüller arası gezinme (ev simgesi, geri tuşu).
4. Mevcut kullanıcının güncelleme yolu.

✅ *Başarı kriteri:* Bölüm 3.3 ve 4.2'deki kriterler.

**Faz U3 — Experience: kayıt, Takip, Kayıtlarım**

1. İş Ekle sekmesi, manuel form, item detayı, silme/geri al.
2. Takip sekmesi ve chapter detayı.
3. Kayıtlarım: arama, filtreler, sıralama.
4. Logbook → Experience eşlemesi: Ayarlar anahtarı, bağlı item'lar, geçmiş kayıtları aktarma sorusu.

✅ *Başarı kriteri:* Manuel item 30 saniyenin altında; 1.000 sahte item'la tüm listeler ve filtreler <200 ms; Bölüm 5.4'teki eşleme kriterleri.

**Faz U4 — Experience: Çıktı ve galeri**

1. Experience Excel şablonu ve dışa aktarım (tümü / filtreli / tarih aralığı).
2. Görsel ZIP'i ve galeri.
3. Yedeklemeye Experience'ı ekle.

✅ *Başarı kriteri:* Filtrelenmiş çıktı ekrandaki listeyle birebir; yedek → sil → geri yükle döngüsü Experience dahil kayıpsız.

**Faz U5 — Tarama (Aşama 1)**

1. Test setinin doğru cevap tablosu.
2. Belge tarayıcı + ML Kit metin tanıma entegrasyonu.
3. Ayıklayıcı modülü ve biçim profilleri; test setine karşı otomatik ölçüm.
4. Dolu form ekranı (tarandı simgesi, “Kontrol et” işaretleri), görselin item'a eklenmesi.

✅ *Başarı kriteri:* Bölüm 6.6'daki kriterler.

**Faz U6 — Kapalı beta ve yayın**

1. 5–10 teknisyenle 2 hafta kapalı test.
2. TR ve EN mağaza listeleri, ekran görüntüleri.
3. `stamplogbook.app` yayında.

✅ *Başarı kriteri:* Beta kullanıcılarının en az yarısı 2. haftada hâlâ Experience'a item giriyor; taranan item'larda kullanıcı ortalama 2'den az alan düzeltiyor; güncellemeyle veri kaybeden kullanıcı yok.

**Faz U7 — Akıllı tarama (koşullu)**

Sadece Faz U5'in ölçümü hedefin altında kalırsa: Bölüm 6.4'teki Aşama 2.

## 11. Sonraki fikirler

Bu güncellemenin kapsamında değil; sıralama önem sırasına göre.

1. **Taramayı Logbook'a açmak:** ortak form sayesinde ek işlerde ve normal kayıtlarda da “Tara” butonu. Eşleme açıksa taranan iş iki yere birden düşer.
2. **Deneyim özeti çıktısı:** chapter dağılımı, uçak tipleri, toplam adam/saat, tarih aralığı; iş başvurularında kullanılabilecek tek sayfalık PDF.
3. **Takip grafikleri:** chapter dağılımı ve aylık item sayısı.
4. **Kaydedilmiş filtreler:** “A330 + son 3 ay” gibi sık kullanılan filtreleri tek dokunuşla açmak.
5. **SLOT ile bağlantı:** vardiya bitişinde “Bugün yaptığın işleri kaydettin mi?” hatırlatması.
6. **OJT Logbook modülü:** ana sayfadaki kutu hazır; uçak/motor tipine özel listelerle açılacak.

## 12. Kararlar, malzeme ve sonraki adımlar

### Kararlar (08.11.2026)

1. **Zorunlu alanlar:** Experience'ta şimdilik sadece ATA chapter, açıklama ve tarih zorunlu; “Eksik” rozeti mantığı uygulanır.
2. **B2 Logbook:** Ana sayfada “Yakında” görünür; yazılım altyapısı arka planda hazır tutulur.
3. **Köprü:** Yön Logbook → Experience. Ayarlar'daki eşleme anahtarı açıksa Logbook'a eklenen işler otomatik olarak Experience'a da eklenir.
4. **Akıllı tarama:** Eklenirse şimdilik ücretsiz.

### Senden beklenen malzeme

1. **Task card test seti:** 20–30 fotoğraf, mümkün olduğunca farklı kurum ve biçimlerden, kişisel bilgileri kapatılmış.
2. **STAMP logosu** (SVG); hoş geldin ekranı ve ikon için.
3. **stamplogbook.app** alan adının durumu.

### Hemen sonraki adımlar

1. Faz U1'i başlat: metinleri ARB'ye taşı, veritabanı geçişini yaz, ek iş formunu ortak bileşene çevir.
2. Aynı gün task card fotoğraflarını toplamaya başla.
3. Alan adını al ve tek sayfalık tanıtımı yayına koy.
