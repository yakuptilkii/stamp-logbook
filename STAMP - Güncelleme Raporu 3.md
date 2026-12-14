# STAMP — Güncelleme Raporu 3

**Tarih:** 22 Kasım 2026  
**Proje:** STAMP (Uçak Bakım Teknisyeni OJT & Deneyim Kayıt Uygulaması)  
**Referans Doküman:** `logbook — Proje Temel Raporu.md`  
**Kapsam:** Excel Veri İçe Aktarma (Experience & Logbook), Hızlı Not Sistemi, Ayarlar Ekranı Yeniden Yapılandırması ve "AI ile Tara" Bağlantı Sorunu Çözümü.

---

## Yönetici Özeti

Bu güncelleme paketi; sahadaki uçak bakım teknisyenlerinin mevcut Excel kayıtlarını uygulamaya zahmetsizce taşımasını, vardiya sırasında hızlı not alabilmesini, Ayarlar ekranının daha düzenli ve hiyerarşik bir yapıya kavuşmasını ve task card tarama özelliğindeki kritik bağlantı hatasının giderilmesini amaçlamaktadır. Tüm geliştirmeler, uygulamanın temel prensibi olan **"hangarda tek elle, 30 saniyede hızlı kayıt ve düşük bilişsel yük"** yaklaşımına uygun olarak kurgulanmıştır.

---

## 1. Excel'den Toplu İçe Aktarma Sistemi (Experience & Logbook)

Mevcut kayıtlarını halihazırda Excel dosyalarında tutan teknisyenlerin uygulamaya geçişini kolaylaştırmak amacıyla **Ayarlar** ekranı üzerinden erişilebilen iki aşamalı bir Excel içe aktarma (import) modülü eklenecektir.

### 1.1. Genel İş Akışı (Örnek Senaryo: 100 İşlik Excel Dosyası)

Kullanıcı cihazındaki `.xlsx` veya `.xls` uzantılı Excel dosyasını seçip sisteme yüklediğinde süreç iki ana fazda işleyecektir:

1. **Faz A — Experience (Deneyim Kayıtları) Doğrudan Aktarımı**
2. **Faz B — Logbook (Katalog İşleri) Akıllı Eşleştirme ve Kullanıcı Onayı**

---

### 1.2. Faz A: Experience Modülüne Doğrudan Aktarım

- **Veri Okuma:** Yüklenen Excel dosyasındaki her bir iş satırı ayrı ayrı ayrıştırılır. Sistem; tarih (`Date`), istasyon (`Location`), uçak tipi (`A/C Type`), tescil (`Registration`), iş emri/kart referansı (`Maintenance Record Reference`), iş açıklaması (`Task Description`) ve onaylayıcı (`Supervisor`) sütunlarını otomatik olarak okur.
- **Kayıt Oluşturma:** Okunan her iş satırı, kullanıcıdan ek onay beklenmeksizin ayrı birer kayıt olarak doğrudan **Experience** bölümüne eklenir.
- **Eksik Veri Kontrolü ve Bildirimi:** Satırlarda zorunlu veya önerilen alanlardan biri boşsa (örneğin tescil, tarih veya onaylayıcı bilgisi yoksa) kayıt yine de içeri alınır; ancak işlem sonunda kullanıcıya **hangi satırlarda hangi bilgilerin eksik olduğunu gösteren net bir özet rapor** sunulur.

---

### 1.3. Faz B: Logbook Akıllı Eşleştirme ve Onay Ekranı

Logbook modülü, B1 (46 chapter, 441 iş) veya B2 kataloğundaki standart iş tanımlarını içerir. Kullanıcıların kendi Excel dosyalarındaki iş açıklamaları ise genellikle iş emrine özel ekler barındırır.

- **Örnek Eşleştirme Senaryosu:**
  - **Logbook Katalog Tanımı:** `"Main Wheel Replacement"` (ATA 32)
  - **Kullanıcı Excel Tanımı:** `"#4 Main Wheel Replacement New One"`
- **Eşleştirme Motoru Kuralları:**
  - Metin normalizasyonu yapılır (baştaki `#4`, `1.`, parantez içi notlar veya sondaki `New One`, `RH/LH` gibi değişken ifadeler ayıklanarak çekirdek iş tanımı analiz edilir).
  - Excel satırında ATA Chapter bilgisi varsa öncelikli olarak ilgili chapter içindeki işlerle, yoksa tüm katalog genelinde benzerlik (fuzzy/semantic matching) taraması yapılır.
  - **Çoklu Eşleşme Desteği:** Excel'deki tek bir iş, katalogdaki birden fazla benzer işle eşleşebilir (örneğin farklı chapter'larda yer alan `"Troubleshoot faulty system"` veya benzer komponent değişimleri).
- **Kullanıcı Onay Ekranı (Match Review UI):**
  - Experience aktarımı tamamlandıktan hemen sonra kullanıcıya **"Logbook Eşleşme Onayı"** ekranı açılır.
  - Her eşleşme kartında Excel'deki ham iş tanımı + iş detayları ile Logbook'taki eşleşen katalog işi (veya birden fazla aday varsa seçim listesi) yan yana gösterilir.
  - Kullanıcı her bir eşleşme için **Onayla**, **Farklı İş Seç** veya **Atla** aksiyonlarını alabilir.
- **Logbook'a Yazma ve Eksik Alan Uyarısı:**
  - Kullanıcının onayladığı kayıtlar, Excel'deki detaylarıyla birlikte Logbook'taki ilgili katalog işinin altına doldurulur (mevcut aktif/pasif kayıt kurallarına uygun şekilde).
  - Logbook formatı için gerekli olan alanlardan (Tarih, Location, A/C Type, Registration, Supervisor vb.) Excel satırında eksik olanlar varsa sistem kullanıcıyı açıkça uyarır ve eksik alanları tamamlaması için yönlendirir.

---

## 2. Notlar Modülü ve "Hızlı Not" Özelliği

Mevcut Notlar ekranı teknik yapısı itibarıyla detaylı bir **Arıza Takip ve Çözüm Ekranı** niteliğindedir. Bu yapının sağladığı değer korunurken, vardiya sırasında pratik not almayı sağlayacak hafif bir **Hızlı Not** akışı sisteme dahil edilecektir.

### 2.1. Mevcut Ekranın Korunması ve "Hızlı Not" Ekleme

- **Arıza Takip Ekranı Korunur:** Mevcut detaylı arıza/çözüm kayıt ekranı olduğu gibi korunacaktır.
- **"Hızlı Not" Butonu ve Formu:**
  - Kullanıcının saniyeler içinde not alabilmesi için ekrana belirgin bir **"Hızlı Not"** butonu eklenecektir.
  - Hızlı Not formu yalnızca **3 temel alandan** oluşacaktır:
    1. **Chapter:** İlgili ATA Chapter seçimi (örn. `ATA 27 - Flight Controls`).
    2. **Alt Başlık:** Notun kısa konu başlığı.
    3. **Not:** Serbest metin açıklama alanı.
  - **Gruplandırma:** Oluşturulan hızlı notlar karmaşık filtreler yerine doğrudan **Chapter** başlıkları altında gruplanarak listelenecektir.

### 2.2. Follow-Up Kutusu Güncellemeleri

- **Yönlendirme Düzeltmesi:** Ana ekranda veya ilgili dashboard'da yer alan **Follow-Up** kutusundaki **"Hızlı Not"** butonuna basıldığında, artık detaylı arıza kayıt ekranı değil, **yeni eklenen sade "Hızlı Not" alma ekranı** açılacaktır.
- **Alt Açıklama Metni (Subtitle):** Follow-Up kutusunun altındaki açıklama metni tam olarak aşağıdaki şekilde güncellenecektir:
  > **`Arızalar, çözümleri ve notların`**

---

## 3. Ayarlar (Settings) Ekranı Yeniden Yapılandırması

Ayarlar ekranındaki kalabalığı azaltmak, ilgili alanları mantıksal gruplar altında toplamak ve ekran yüksekliğini optimize etmek amacıyla aşağıdaki yapısal değişiklikler uygulanacaktır.

### 3.1. Yeni Hiyerarşik Yapı

| Bölüm / Öğe | Davranış / Konum | İçerik ve Detaylar |
| :--- | :--- | :--- |
| **1. Kayıtlı Hızlı Seçimler** | **Açılır / Kapanır (Accordion)** | Varsayılan olarak kapalı/kompakt durur; dokunulduğunda genişler. Mevcut hızlı seçim listelerinin (Location, A/C Type, Registration) **altına "Onaylayıcılar" (Supervisors)** bölümü eklenecektir. |
| **2. Kullanıcı Bilgileri** | **Açılır / Kapanır (Accordion)** | Yeni bir ana grup oluşturulacak ve açılır/kapanır yapıda olacaktır. Altında sırasıyla şu alanlar yer alacaktır:<br>• **Dil** (Uygulama arayüz dili)<br>• **Lisans Kategorisi** (B1 / B2 seçimi)<br>• **Trainee (Trainer) Bilgileri** (Ad Soyad, Doğum Tarihi, Lisans No)<br>• **Şirket Bilgileri** (Bakım Kuruluşu, Onay No, Location, Eğitim Başlangıç/Bitiş Tarihi) |
| **3. Veri İçe Aktarma** | Ayarlar İçi Eylem Kartı | **Madde 1** kapsamında geliştirilen **Excel'den İçe Aktar (Logbook & Experience)** özelliği Ayarlar ekranında yer alacaktır. |

### 3.2. Ayarlar Ekranından Kaldırılacak Öğeler

1. **AI İzin Butonlarının Kaldırılması:**
   - Ayarlar ekranında dağınık halde bulunan AI, kamera, galeri vb. izin butonları/anahtarları Ayarlar'dan tamamen kaldırılacaktır.
   - Bu izinler, kullanıcı uygulamayı ilk kez açtığında (onboarding akışında) **tek bir toplu izin ekranı** üzerinden sunulacaktır.
2. **OCR Tarama Testinin Kaldırılması:**
   - Geliştirme sürecinde kullanılan **"OCR Tarama Testi"** seçeneği artık ihtiyaç kalmadığı için Ayarlar ekranından tamamen kaldırılacaktır.

---

## 4. "AI ile Tara" Bağlantı Hatası Analizi ve Çözüm Planı

### 4.1. Sorun Tanımı

Task card veya iş emri belgelerinden otomatik veri okumak için kullanılan **"AI ile Tara"** özelliği tetiklendiğinde, sistem sürekli olarak **`"Bağlantı kurulamadı"`** hatası vermekte ve tarama işlemini gerçekleştirememektedir.

### 4.2. Kök Neden İnceleme Kontrol Listesi

Hatanın temel kaynağını kesinleştirmek ve kalıcı olarak çözmek için aşağıdaki teknik noktalar sırasıyla denetlenecektir:

1. **API Anahtarı ve Kimlik Doğrulama (Auth / Config):**
   - AI servisine ait API anahtarının üretim (release) derlemesine doğru enjekte edilip edilmediği (`.env` veya `--dart-define` yapılandırması).
   - Google Cloud / AI sağlayıcı konsolunda API anahtarına tanımlı **Android Paket Adı / SHA-1 sertifika kısıtlamalarının** mevcut derleme imzasıyla uyuşup uyuşmadığı.
2. **Ağ İzinleri ve Derleme Kuralları (Manifest & ProGuard):**
   - `AndroidManifest.xml` dosyasında `<uses-permission android:name="android.permission.INTERNET" />` ve `ACCESS_NETWORK_STATE` izinlerinin release modunda aktif olduğu.
   - `minifyEnabled true` aktifse, **ProGuard / R8** kurallarının HTTP istemcisi (Dio/http) veya SSL sertifika doğrulama sınıflarını bozup bozmadığı.
3. **Endpoint, Model Sürümü ve İstek Zaman Aşımı (Timeout / Payload):**
   - İstek atılan AI model adının veya API endpoint URL'sinin güncel olup olmadığı (HTTP `400`, `403` veya `404` dönen yanıtların istemci tarafındaki genel bir `catch` bloğunda yakalanıp kullanıcıya tek tip `"Bağlantı kurulamadı"` mesajı olarak yansıtılması).
   - Yüksek çözünürlüklü kamera görüntüsünün sıkıştırılmadan gönderilmesi nedeniyle oluşan **bağlantı zaman aşımı (Timeout)** veya **dosya boyutu sınırı (`413 Payload Too Large`)** hataları.

### 4.3. Çözüm Adımları ve İyileştirmeler

- **Detaylı Hata Yakalama ve Loglama:** Genel `catch` bloğu ayrıştırılarak `SocketException` (internet yok), `TimeoutException` (zaman aşımı) ve HTTP durum kodları (`401/403` yetki hatası, `429` kota aşımı, `500` sunucu hatası) ayrı ayrı loglanacaktır.
- **Görüntü Optimizasyonu:** AI servisine gönderilmeden önce task card görseli otomatik olarak sıkıştırılacak (uzun kenar maks. `1600 px`, JPEG kalite `~%80`) ve istek zaman aşımı süresi en az `30 saniye` olarak ayarlanacaktır.
- **Kullanıcı Dostu Hata Mesajları:** Kullanıcıya kör bir `"Bağlantı kurulamadı"` uyarısı yerine sorunun kaynağını anlatan net bir mesaj (örn. *"İnternet bağlantınızı kontrol edin"* veya *"Sunucu yanıt vermedi, tekrar deneyin"*) ile birlikte **"Tekrar Dene"** butonu sunulacaktır.

---

## 5. Geliştirme ve Test Kabul Kriterleri (Checklist)

- [ ] **Excel İçe Aktarma (Experience):** 100 satırlık örnek bir Excel yüklendiğinde tüm satırlar Experience listesine eksiksiz aktarılıyor ve eksik sütun içeren satırlar kullanıcıya raporlanıyor.
- [ ] **Excel İçe Aktarma (Logbook Eşleştirme):** `"#4 Main Wheel Replacement New One"` gibi karmaşık metinler Logbook'taki `"Main Wheel Replacement"` işiyle eşleşiyor, çoklu adaylar listeleniyor ve yalnızca kullanıcının onayladığı kayıtlar Logbook'a yazılıyor.
- [ ] **Hızlı Not & Follow-Up:** Follow-Up kutusundaki "Hızlı Not" butonu yeni sade formu (Chapter, Alt Başlık, Not) açıyor; notlar Chapter bazında gruplanıyor ve kutu altında `"Arızalar, çözümleri ve notların"` yazıyor.
- [ ] **Ayarlar Yapılandırması:** "Kayıtlı Hızlı Seçimler" (içinde Onaylayıcılar ile) ve "Kullanıcı Bilgileri" (Dil, Lisans Kategorisi, Trainee/Trainer ve Şirket Bilgileri ile) açılır/kapanır çalışıyor; AI izin butonları ve OCR testi Ayarlar'dan kaldırılmış durumda.
- [ ] **Toplu İzin Ekranı:** AI ve medya izinleri uygulama ilk açılışında toplu olarak sunuluyor.
- [ ] **AI ile Tara:** Gerçek cihazda mobil veri ve Wi-Fi üzerinden task card taraması `"Bağlantı kurulamadı"` hatası vermeden çalışıyor ve ilgili alanları başarıyla dolduruyor.