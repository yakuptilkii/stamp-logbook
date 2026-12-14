# STAMP — Web Site Güncelleme Raporu

**Tarih:** 26 Kasım 2026

**Proje:** STAMP (Uçak Bakım Teknisyeni OJT & Deneyim Kayıt Uygulaması — Tanıtım Web Sitesi)

**Referans Dokümanlar:** `logbook — Proje Temel Raporu.md`, `STAMP_Guncelleme_Raporu_3.md`, `STAMP_Guncelleme_Raporu_4.md`

**Kapsam:** Tanıtım Web Sitesi Bilgi Mimarisi, Ana Sayfa ve Modül Detay Sayfaları (`Logbook`, `Experience`, `Follow-Up`), Dinamik/İnteraktif Deneyim Kurgusu, Uygulama Teması ile Görsel Uyum ve Ekran Görüntüsü (Mockup) Yerleşim Planı.

---

## Yönetici Özeti

**STAMP** mobil uygulamasının dijital vitrini olacak tanıtım web sitesi; B1 ve B2 lisansına hazırlanan uçak bakım teknisyenlerine, OJT adaylarına ve bakım kuruluşu yetkililerine ürünün temel değer önerisini (*"İşi yaptığın an 30 saniyede kaydet, defterin kendiliğinden dolsun, eksik chapter'ları her an gör."*) doğrudan ve etkileyici biçimde aktarmak üzere tasarlanacaktır.

Web sitesi statik bir broşür yerine; uygulamanın **koyu/açık hangar temasını** birebir yansıtan, kaydırma (scroll) animasyonlarıyla desteklenen, ziyaretçinin web sayfası üzerinden uygulamanın temel mekaniklerini deneyimleyebildiği **canlı, dinamik ve uygulama içi örnek görsellerle zenginleştirilmiş** çok sayfalı bir platform olarak inşa edilecektir.

---

## 1. Bilgi Mimarisi ve Site Haritası

Web sitesi, ziyaretçilerin hem genel ürün vizyonunu hızlıca kavramasını hem de her bir ana modülü derinlemesine incelemesini sağlayacak **4 ana sayfalı** bir mimariye sahip olacaktır:

```text
STAMP Web Sitesi
├── / (Ana Sayfa — Genel Bakış, Değer Önerisi ve Modül Vitrini)
├── /logbook (Logbook — Katalog Takibi, Aktif/Pasif Kayıt ve Excel Çıktıları)
├── /experience (Experience — Deneyim Geçmişi, Akıllı Excel İçe Aktarma ve Ek İşler)
└── /follow-up (Follow-Up — Hızlı Notlar, Arıza Takibi ve ATA Chapter Gruplandırması)
```

### Ortak Üst Menü (Navbar) ve Alt Bilgi (Footer) Yapısı

* **Sabit Üst Menü (Sticky Glassmorphism Header):**
  * **Sol:** STAMP logosu ve lisans rozeti (`B1 / B2 Ready`).
  * **Orta:** Sayfa bağlantıları (`Ana Sayfa`, `Logbook`, `Experience`, `Follow-Up`).
  * **Sağ:** Canlı **Tema Değiştirici (Koyu / Açık Hangar Modu)** butonu ve dikkat çekici **"Uygulamayı İndir"** aksiyon butonu (App Store & Google Play / QR Kod penceresi açar).
* **Alt Bilgi (Footer):**
  * Uygulama indirme bağlantıları, gizlilik vurgusu (*"Verileriniz ve task card fotoğraflarınız yalnızca kendi cihazınızda saklanır"*), iletişim kanalları ve sürüm bilgisi.

---

## 2. Sayfa Kurguları ve İçerik Detayları

### 2.1. Ana Sayfa (`/`)

Ana sayfa, ziyaretçiyi ilk 5 saniyede yakalayan dinamik bir giriş ve tüm ekosistemi özetleyen akıcı bir hikâye kurgusuna sahip olacaktır:

1. **Hero Alanı (Dinamik Giriş):**
   * **Ana Başlık:** *"Uçak Bakım Kayıtlarınızı Hangarda 30 Saniyede Tamamlayın."*
   * **Alt Başlık:** *"Vardiya sonu Excel yorgunluğuna son. B1/B2 OJT defterinizi iş başında doldurun, eksik ATA chapter'larınızı anlık takip edin, tek tuşla resmi formata dönüştürün."*
   * **Canlı Görsel:** Sağ tarafta hafif perspektifli, yüzen (floating) 3D/2D mobil cihaz çerçevesi içinde animasyonlu bir kayıt akışı (Chapter seçimi → Tescil/Onaylayıcı seçimi → `%53` ilerleme halkasının artışı).
   * **CTA Butonları:** *"Hemen İndir"* (birincil) ve *"Özellikleri Keşfet"* (ikincil).
2. **Problem vs. STAMP Çözümü (İnteraktif Karşılaştırma):**
   * Geleneksel yöntemdeki acı noktaları (unutulan tescil/referans numaraları, bilgisayarda satır kaydırma riski, görünmeyen eksik chapter'lar) ile STAMP'ın sunduğu hız ve güveni yan yana kıyaslayan etkileşimli kartlar.
3. **Üç Temel Modül Vitrini (Detay Sayfalarına Yönlendirme):**
   * **Logbook Kartı:** 46 ATA Chapter ve 441 işlik katalog yönetimi + tek tuşla Excel çıktısı → *"Logbook'u İncele →"* (`/logbook`)
   * **Experience Kartı:** Mevcut 100+ işlik Excel dosyalarını saniyeler içinde içe aktarma ve deneyim arşivi → *"Experience'ı İncele →"* (`/experience`)
   * **Follow-Up Kartı:** Sahada hızlı not alma ve yapılandırılmış arıza/çözüm takibi → *"Follow-Up'ı İncele →"* (`/follow-up`)
4. **AI ile Task Card Tarama Vitrini:**
   * Kamera ile task card fotoğrafı çekildiğinde tescil, tarih ve iş emri referans numarasının yapay zeka tarafından otomatik okunup forma aktarıldığını gösteren animasyonlu tarama efekti.
5. **Rakamlarla STAMP Güven Şeridi:**
   * `46 ATA Chapter` · `441 B1 Katalog İşi` · `<30 sn Kayıt Süresi` · `%100 Çevrimdışı & Cihaz İçi Veri Güvenliği`.

---

### 2.2. Logbook Özellik Sayfası (`/logbook`)

Bu sayfa, uygulamanın kalbi olan katalog takibi ve resmi formatta Excel üretim yeteneklerini teknik detaylarıyla anlatacaktır:

* **Hero Bölümü:** *"Defteriniz İş Yaptıkça Kendiliğinden Dolsun."* — Yanında Logbook ana ekranı ve chapter listesi uygulama görseli.
* **Özellik 1 — Kapsamlı ATA Chapter Kataloğu (B1 & B2):**
  * B1 için 46 chapter ve 441 işin düzenli listesi; akıllı arama çubuğu (`wheel remove` gibi çoklu kelime ve Türkçe/İngilizce karakter uyumlu hızlı filtreleme).
* **Özellik 2 — 30 Saniyede Kayıt ve Son Kullanılanlar Ergonomisi:**
  * Eldivenle ve tek elle kullanıma uygun büyük dokunma alanları; `Location` (IST, SAW), `A/C Type`, `Registration` ve `Supervisor` için tek dokunuşluk hızlı seçim çipleri; *"Aynı detaylarla başka iş ekle"* vardiya modu.
* **Özellik 3 — Akıllı Aktif / Pasif Kayıt Mekaniği:**
  * Aynı işin farklı tarihlerde tekrar yapılması durumunda tüm kayıtların saklanmasını, ancak defter çıktısına ve yüzdelere yalnızca kullanıcının seçtiği **Aktif** kaydın yansımasını gösteren görsel şema.
* **Özellik 4 — Canlı İlerleme Takibi & Eksik Chapter Rehberi:**
  * Genel doluluk halkası, chapter bazında yatay ilerleme çubukları ve *"En Eksik 3 Chapter"* öneri kartı.
* **Özellik 5 — Tek Tuşla İki Farklı Excel Çıktısı:**
  * **Deftere Dönüştür:** Tüm chapter ve işlerin yer aldığı, kapak ve imza alanları hazır tam OJT Excel dosyası.
  * **Yapılan İşleri İndir:** Yalnızca tamamlanan aktif işlerin orijinal iş numaraları korunarak listelendiği özet çıktı.

---

### 2.3. Experience Özellik Sayfası (`/experience`)

Bu sayfa, teknisyenlerin geçmişten bugüne tüm bakım tecrübelerini tek merkezde toplamasını ve mevcut Excel dosyalarını kaybetmeden sisteme aktarmasını anlatacaktır:

* **Hero Bölümü:** *"Tüm Bakım Geçmişiniz Tek Yerde. Eski Excel'leriniz Saniyeler İçinde Uygulamada."* — Yanında Experience listesi ve Excel içe aktarma onay ekranı görseli.
* **Özellik 1 — Akıllı Excel İçe Aktarma (Toplu Veri Taşıma):**
  * Halihazırda elinde 100+ iş yazılı Excel dosyası bulunan teknisyenler için geliştirilen iki aşamalı aktarım motoru:
    1. **Doğrudan Experience Aktarımı:** Excel sütunlarındaki tarih (seri tarih ve farklı format destekli), istasyon, uçak tipi, tescil, referans ve onaylayıcı bilgilerinin otomatik ayrıştırılıp kaydedilmesi.
    2. **Akıllı Logbook Eşleştirme & Kullanıcı Onayı:** Excel'deki `#4 Main Wheel Replacement New One` gibi serbest metinlerin katalogdaki `Main Wheel Replacement` ile eşleştirilmesi ve kullanıcının onay kutucuklarıyla (checkbox) dilediği kayıtları seçerek Logbook'a aktarması.
* **Özellik 2 — Kronolojik Deneyim Arşivi:**
  * Tarihe ve filtreye göre gruplanmış (`Bu Hafta`, `Bu Ay`, `Daha Eski`) tüm bakım kayıtlarına anında erişim, düzenleme ve aktif/pasif durum yönetimi.
* **Özellik 3 — Ek İşler (Additional Tasks):**
  * Standart katalog listesinde yer almayan özel bakım işlemlerinin ilgili ATA chapter altında kaydedilmesi ve Excel'deki *Additional Tasks* bölümüne otomatik aktarılması.
* **Özellik 4 — Task Card Fotoğraf Arşivi ve `.zip` Yedekleme:**
  * Her kayda en fazla 3 adet sıkıştırılmış task card fotoğrafı ekleme; galeriyi kirletmeden cihaz içinde güvenle saklama ve tek dokunuşla fotoğraflar dahil tam `.zip` yedek alma/geri yükleme.

---

### 2.4. Follow-Up Özellik Sayfası (`/follow-up`)

Bu sayfa, vardiya sırasında sahada tutulan pratik notlar ile detaylı arıza/çözüm kayıtlarının düzenli yönetimini tanıtacaktır:

* **Hero Bölümü:** *"Sahadaki Notlarınız ve Arıza Çözümleriniz Artık Kaybolmuyor."* — Yanında Follow-Up ekranının 4 sekmeli arayüz görseli.
* **Özellik 1 — Net Ayrıştırılmış 4 Sekmeli Mimari:**
  * **`Notlar`:** Yalnızca hızlı vardiya notlarına ayrılmış sade ekran ve tek dokunuşluk `+ Not` butonu.
  * **`Arızalar`:** Detaylı arıza takip ve çözüm kayıtlarına özel ekran ve `+ Arıza` butonu.
  * **`Bölümler`:** Hem hızlı notların hem de arıza kayıtlarının ilgili ATA Chapter başlıkları altında bir arada gruplandığı teknik görünüm.
  * **`Ara`:** Tüm notlar, belirtiler ve çözümler içinde anlık anahtar kelime araması.
* **Özellik 2 — Saniyeler İçinde "Hızlı Not" Alma:**
  * Vardiya yoğunluğunda yalnızca **ATA Chapter**, **Alt Başlık** ve **Not** alanlarını doldurarak anında kayıt oluşturma.
* **Özellik 3 — Yapılandırılmış Arıza ve Çözüm Takibi:**
  * Karşılaşılan arızanın belirtisi, uygulanan bakım adımları ve nihai çözümünün kayıt altına alınarak gelecekteki benzer arızalar için kişisel bilgi bankasına dönüştürülmesi.

---

## 3. Görsel Kimlik, Tema ve Tasarım Sistemi

Web sitesi, ziyaretçiye uygulamanın kendisini kullanıyormuş hissi vermek için mobil uygulamanın görsel dilini birebir benimseyecektir:

| Tasarım Öğesi | Uygulama & Web Sitesi Standardı |
| :--- | :--- |
| **Renk Paleti (Tema)** | **Varsayılan Koyu Hangar Modu** (Düşük parlama, derin lacivert/antrasit zemin `#0B1120` & `#111827`) + kullanıcı tercihine bağlı **Yüksek Kontrastlı Açık Mod** (`#F8FAFC`). |
| **Vurgu & Durum Renkleri** | **Havacılık Mavisi** (`#2563EB` / `#38BDF8` — Birincil aksiyonlar), **Aktif Kayıt Yeşili** (`#10B981` — Tamamlanan işler ve aktif rozetler), **Uyarı Kehribarı** (`#F59E0B` — Eksik alan ve düşük güven uyarısı), **Pasif Gri** (`#64748B`). |
| **Tipografi** | Başlık ve arayüz metinlerinde modern geometrik sans-serif (**Inter** veya **Plus Jakarta Sans**); ATA chapter kodları, tescil numaraları (`TC-JNA`) ve iş emri referanslarında teknik okunabilirlik için **JetBrains Mono**. |
| **Arayüz Bileşenleri** | Yüksek kontrastlı kart sınırları (`1px solid`), yuvarlatılmış rozetler/çipler, ilerleme halkaları ve dokunma dostu geniş butonlar. |

---

## 4. Dinamik ve Canlı Web Deneyimi (İnteraktif Bileşenler)

Sitenin "canlı ve dinamik" karakterini oluşturmak için sayfalara aşağıdaki etkileşimli mekanikler entegre edilecektir:

1. **Canlı İnteraktif Kayıt & İlerleme Simülatörü (Ana Sayfa & Logbook):**
   * Ziyaretçi sayfa üzerindeki etkileşimli mini uygulama ekranında örnek bir iş (örn. `ATA 32 - Main Wheel Replacement`) seçip tescil/istasyon çipine tıkladığında; sağdaki **Genel İlerleme Halkası** ve **ATA 32 Çubuğu** canlı animasyonla güncellenecek ve örnek Excel önizleme satırının anlık olarak dolduğu gösterilecektir.
2. **İnteraktif Excel Eşleştirme Önizlemesi (Experience Sayfası):**
   * Sol tarafta karmaşık satırlı örnek bir Excel tablosu (`#4 Main Wheel Replacement New One`), ortada animasyonlu analiz akışı, sağ tarafta ise kullanıcının tiklerini (`✓`) açıp kapatabildiği canlı **Logbook Eşleşme Onayı** kartları yer alacaktır.
3. **Canlı AI Tarama (OCR) Animasyonu (Ana Sayfa):**
   * Örnek bir *Task Card* görseli üzerinde aşağı-yukarı hareket eden tarama çizgisi ile `A/C Reg`, `Date` ve `WO Ref` alanlarının vurgulanıp doğrudan form kutucuklarına yerleşmesini gösteren döngüsel mikro-animasyon.
4. **Sekme Geçişli Follow-Up Önizleyici (Follow-Up Sayfası):**
   * Ziyaretçinin `Notlar`, `Arızalar` ve `Bölümler` sekmeleri arasında tıklayarak geçiş yapabildiği interaktif mobil ekran önizlemesi.
5. **Scroll Bazlı Mikro-Etkileşimler:**
   * Sayfa kaydırıldıkça sayacın sıfırdan `441`'e ulaşması, kartların yumuşak geçişle belirmesi ve cihaz mockup'larının derinlik hissi veren parallax hareketleri.

---

## 5. Uygulama İçi Örnek Görseller (Mockup Envanteri)

Web sitesinin tüm sayfaları, gerçek uygulama arayüzünden alınan yüksek çözünürlüklü ekran görüntüleri (hem Koyu hem Açık tema uyumlu cihaz çerçeveleri içinde) ile zenginleştirilecektir:

| Görsel Kodu | Kullanılacağı Sayfa | İçerik ve Sahne Detayı |
| :--- | :--- | :--- |
| **`IMG-01`** | Ana Sayfa (Hero) | **Logbook Ana Ekranı:** Üstte `B1` rozeti, arama kutusu, ATA Chapter listesi ve ince ilerleme çubukları. |
| **`IMG-02`** | Ana Sayfa (AI Bölümü) | **AI ile Task Card Tarama:** Kamera kadrajı içinde task card ve otomatik dolmuş kayıt formu alanları. |
| **`IMG-03`** | Logbook Sayfası | **30 Saniyelik Kayıt Formu:** `IST`, `B737-800`, `TC-JNA` hızlı seçim çipleri ve onaylayıcı seçimi. |
| **`IMG-04`** | Logbook Sayfası | **Aktif / Pasif İş Detay Ekranı:** Üstte yeşil çerçeveli *Aktif* kart, altta *Pasif* kart ve *"Aktif Yap"* butonu. |
| **`IMG-05`** | Logbook Sayfası | **İlerleme & Excel Çıktı Ekranı:** `%53` halka grafik, *"En Eksik 3 Chapter"* ve üretilmiş `.xlsx` form önizlemesi. |
| **`IMG-06`** | Experience Sayfası | **Excel İçe Aktarma Onay Ekranı:** Eşleşen iş listesi, seçim tikleri ve 2 satırlı *"Onaylananları Logbook'a Yaz"* butonu. |
| **`IMG-07`** | Experience Sayfası | **Kayıtlarım & Fotoğraf Önizleme:** Tarihe göre gruplanmış deneyim listesi ve ekli task card fotoğrafı. |
| **`IMG-08`** | Follow-Up Sayfası | **Notlar & Arızalar Sekmeleri:** Alt menüde `Notlar | Arızalar | Bölümler | Ara` yapısı ve Hızlı Not formu. |
| **`IMG-09`** | Follow-Up Sayfası | **Bölümler (ATA Chapter) Görünümü:** Chapter başlıkları altında gruplanmış not ve arıza kartları. |

---

## 6. Teknik Altyapı, Performans ve SEO Gereksinimleri

* **Frontend Teknolojisi:** Hızlı sayfa geçişleri, SEO uyumluluğu ve zengin animasyon performansı için **Next.js (React)** + **Tailwind CSS** + **Framer Motion** mimarisi.
* **Tam Duyarlı Tasarım (Mobile-First Responsive):** Hedef kitle olan teknisyenlerin web sitesini büyük oranda mobil cihazlardan ziyaret edeceği öngörülerek, tüm interaktif simülatörler ve ekran görselleri mobil ekranlarda kusursuz ölçeklenecek şekilde tasarlanacaktır.
* **Performans Hedefi:** Görsellerin `WebP/AVIF` formatında sıkıştırılması, lazy-loading uygulanması ve Google Lighthouse performans skorunun **90+** seviyesinde tutulması.
* **Dönüşüm ve İndirme Akışı:** Masaüstü ziyaretçiler için ekranda beliren **QR Kod** ile telefonu okutup doğrudan mağazaya geçiş; mobil ziyaretçiler için cihaz işletim sistemini (iOS/Android) otomatik algılayarak tek dokunuşla ilgili mağaza sayfasına yönlendirme.

---

## Özet Uygulama Kontrol Listesi

| Aşama | Görev | Çıktı |
| :--- | :--- | :--- |
| **1. Tasarım Sistemi** | Uygulamanın koyu/açık hangar temasını web renk ve tipografi token'larına dönüştür. | UI Kit & Tema Değiştirici |
| **2. Görsel Üretimi** | Envanterdeki (`IMG-01` – `IMG-09`) uygulama içi ekran görüntülerini cihaz çerçeveleriyle hazırla. | Yüksek Çözünürlüklü Mockup Seti |
| **3. Ana Sayfa (`/`)** | Hero, Problem/Çözüm, 3 Modül Vitrini, AI Tarama animasyonu ve İndirme CTA'larını kodla. | Canlı Ana Sayfa |
| **4. Modül Sayfaları** | `/logbook`, `/experience` ve `/follow-up` detay sayfalarını ve interaktif önizleyicilerini geliştir. | 3 Özel Özellik Sayfası |
| **5. Optimizasyon** | Mobil uyumluluk testleri, SEO meta etiketleri, QR yönlendirme ve hız optimizasyonunu tamamla. | Yayına Hazır Web Sitesi |