# STAMP — Google Play Console Yayın ve Beyan Rehberi (`v1.3.0+4`)

Bu rehber, **STAMP - Logbook Tracker (`app.stamplogbook`)** uygulamasını Google Play Console üzerinde sıfır politika engeliyle yayına almak için hazırlanmıştır.

---

## 1. Hazırlanan Yayın Dosyaları Özeti

| Dosya / Klasör | Açıklama |
|---|---|
| `STAMP-release.aab` (`build/app/outputs/bundle/release/app-release.aab`) | **Google Play'e yüklenecek üretim imzalı Android App Bundle** (`app.stamplogbook`, `v1.3.0`, `versionCode: 4`) |
| `STAMP-release.apk` | Doğrudan cihaz testi ve web sitesi indirmesi için üretim imzalı APK |
| `android/upload-keystore.jks` & `android/KEYSTORE_CREDENTIALS_LOCAL_ONLY.txt` | **ÇOK ÖNEMLİ:** Üretim imzalama anahtarınız ve şifresi (Git'ten gizlenmiştir; mutlaka harici güvenli bir yerde yedekleyin!) |
| `docs/play-store/tr-TR/` ve `docs/play-store/en-US/` | `512×512` ikon, `1024×500` özellik grafiği (Feature Graphic) ve 8'er adet `1080×1920` mağaza ekran görüntüsü |
| `android/fastlane/metadata/android/` | TR ve EN başlık (`<=30`), kısa açıklama (`<=80`), uzun açıklama (`<=4000`) ve sürüm notları |
| `android/scripts/publish_to_play_console.mjs` | Ruby/ek paket gerektirmeyen **tek komutlu Play Console API yükleyici** |

---

## 2. Play Console'da İlk Uygulama Açılışı ve Bana Yetki Verme (5 Dakika)

Google Play güvenlik kuralları gereği **ilk boş uygulama kabuğunu** hesap sahibinin oluşturması gerekir:

1. [Google Play Console](https://play.google.com/console) sayfasında **Uygulama Oluştur (Create app)** butonuna tıklayın:
   - **Uygulama adı:** `STAMP - Logbook Tracker`
   - **Varsayılan dil:** `Türkçe – tr-TR`
   - **Uygulama veya oyun:** `Uygulama (App)`
   - **Ücretsiz veya ücretli:** `Ücretsiz (Free)`
   - Geliştirici Programı Politikaları ve ABD İhracat Yasaları kutularını işaretleyip **Uygulama Oluştur** deyin.
2. **(Otomatik API Yüklemesi İçin Yetki Verme):**
   - Google Cloud Console → *IAM & Admin → Service Accounts* ekranından bir **Service Account** oluşturup JSON anahtarını indirin.
   - Play Console → *Kullanıcılar ve İzinler (Users and permissions)* → **Yeni kullanıcıları davet et** diyerek Service Account e-posta adresini ekleyin; `STAMP - Logbook Tracker` uygulaması için **Yayınlama / Mağaza varlığını yönetme (Release & Store presence)** izinlerini verin.
   - İndirdiğiniz JSON dosyasını `c:\logbook\android\play-service-account.json` adıyla kaydedin.
   - Ardından bana haber verin veya şu tek komutu çalıştırın:
     ```powershell
     node android/scripts/publish_to_play_console.mjs --track internal
     ```
   *(Bu komut imzalı `.aab` dosyasını, Türkçe + İngilizce tüm açıklamaları, `512×512` ikonu, `1024×500` kapak görselini ve 16 ekran görüntüsünü otomatik yükler!)*

---

## 3. Play Console "Uygulama İçeriği" (App Content) Cevap Anahtarı

Sol menüdeki **Politika ve Programlar → Uygulama İçeriği** altındaki tüm anketler için birebir işaretlenecek cevaplar:

### A. Gizlilik Politikası (Privacy Policy)
- **URL:** `https://stamplogbook.app/gizlilik`

### B. Uygulama Erişimi (App Access)
- **Seçim:** *"Tüm işlevler herhangi bir özel erişim olmadan kullanılabilir"* *(Uygulama %100 çevrimdışı açılır; giriş/şifre duvarı yoktur).*

### C. Reklamlar (Ads)
- **Seçim:** *"Hayır, uygulamam reklam içermiyor."*

### D. İçerik Derecelendirmesi (Content Rating — IARC)
- **Kategori:** `Yardımcı Program, Üretkenlik, İletişim veya Diğer (Utility, Productivity, Communication, or Other)`
- **Tüm şiddet, cinsellik, dil, kontrollü madde, kullanıcılar arası açık paylaşım ve konum paylaşımı soruları:** `Hayır (No)` → Sonuç: **3+ / Everyone**.

### E. Hedef Kitle ve İçerik (Target Audience)
- **Hedef Yaş Grubu:** Yalnızca **`18 ve üzeri`** işaretleyin *(Profesyonel sivil havacılık B1/B2 teknisyenleri içindir)*.
- **Mağaza girişi çocukların ilgisini çekebilir mi?:** `Hayır`.

### F. Devlet Uygulamaları / Finans / Sağlık Beyanları
- **Devlet Uygulaması mı? (Government Apps):** **`Hayır`** *(Paket adımız `app.stamplogbook` olarak güncellendiği için resmi kurum taklidi riski tamamen ortadan kaldırılmıştır).*
- **Finansal Özellikler / Sağlık Özellikleri / Haber Uygulaması mı?:** Tümü **`Hayır`**.

### G. Veri Güvenliği (Data Safety) Formu
Uygulamamızda tüm bakım defteri, not ve kanıt fotoğrafları **yalnızca kullanıcının kendi cihazında (SQLite)** tutulur; yalnızca çökme analizi (Firebase Crashlytics) ve kullanıcının kendi isteğiyle tetiklediği AI Belge Okuma (Firebase AI Logic — geçici/ephemeral işleme) ağ isteği yapar:

1. **Uygulamanız gerekli kullanıcı verisi türlerinden herhangi birini topluyor veya paylaşıyor mu?** → **`Evet`** *(Crashlytics ve isteğe bağlı AI belge okuma nedeniyle dürüst beyan en güvenli yoldur).*
2. **Toplanan tüm kullanıcı verileri aktarım sırasında şifreleniyor mu?** → **`Evet`** *(HTTPS / TLS; `usesCleartextTraffic="false"` aktif).*
3. **Kullanıcıların verilerinin silinmesini talep etmeleri için bir yol sunuyor musunuz?** → **`Hayır / Geçerli Değil (Veriler hesapla ilişkilendirilmeden yerel cihazda tutulur ve uygulama içinden veya silinerek anında kaldırılabilir)`** *(Play Console bu seçeneği sunmazsa silme bilgi URL'si olarak `https://stamplogbook.app/gizlilik` girilebilir).*
4. **Veri Türleri Tablosu:**
   - **Uygulama Etkinliği ve Performansı → Kilitlenme Günlükleri (Crash logs) & Tanılama (Diagnostics):**
     - *Toplanıyor mu?* **Evet** | *Paylaşılıyor mu?* **Hayır** | *İsteğe bağlı mı?* **Zorunlu** | *Amaç:* **Uygulama işlevselliği / Analiz (Crashlytics)**.
   - **Fotoğraflar ve Videolar → Fotoğraflar *(Yalnızca kullanıcı "AI ile Tara" butonunu kullanırsa)*:**
     - *Toplanıyor mu?* **Evet — Geçici (Processed ephemerally, bellekte anlık işlenir ve sunucuda saklanmaz)** | *Paylaşılıyor mu?* **Hayır** | *İsteğe bağlı mı?* **Evet, kullanıcılar bu verinin toplanıp toplanmayacağını seçebilir** | *Amaç:* **Uygulama işlevselliği (OCR / Belge metin ayrıştırma)**.
   - **Cihaz veya Diğer Kimlikler (Firebase Installation ID / App Check):**
     - *Toplanıyor mu?* **Evet** | *Paylaşılıyor mu?* **Hayır** | *Amaç:* **Uygulama işlevselliği, Sahtekarlığı önleme ve güvenlik (Günlük AI kota koruması)**.

---

## 4. Mağaza Kategorisi ve İletişim Bilgileri
- **Kategori:** `Üretkenlik (Productivity)` veya `Araçlar (Tools)`
- **Etiketler:** `Productivity`, `Tools`, `Aviation`
- **E-posta:** `destek@stamplogbook.app`
- **Web Sitesi:** `https://stamplogbook.app`
