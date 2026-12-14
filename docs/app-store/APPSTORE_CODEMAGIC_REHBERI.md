# STAMP — App Store Connect & Codemagic.io Yayın Rehberi (`v1.3.0`)

Bu rehber, **`app.stamplogbook`** Bundle ID'li STAMP uygulamasını **Codemagic.io** üzerinden tek tıkla derleyip **TestFlight** ve **App Store**'a göndermek için gereken tüm ayarları ve App Store Connect anket cevaplarını içerir.

---

## 1. Kod ve Xcode Tarafında Yapılan iOS Hazırlıkları

1. **Bundle Identifier & Firebase Uyumu:**
   - Xcode [project.pbxproj](file:///c:/logbook/ios/Runner.xcodeproj/project.pbxproj) (`Runner` = `app.stamplogbook`, `RunnerTests` = `app.stamplogbook.RunnerTests`), [GoogleService-Info.plist](file:///c:/logbook/ios/Runner/GoogleService-Info.plist) ve [firebase_options.dart](file:///c:/logbook/lib/firebase_options.dart) tam eşlendi.
   - `GoogleService-Info.plist` Xcode **Resources** derleme aşamasına eklendi ve Firebase statik SwiftPM bağlama için `-ObjC` (`OTHER_LDFLAGS`) tanımlandı (`iOS 15.0+` hedefi tüm eklentilerle doğrulandı).
2. **iPadOS Paylaşım Koruması (App Review Ret Koruması):**
   - `TARGETED_DEVICE_FAMILY = "1,2"` (iPhone + iPad) aktif olduğundan, Excel, PDF, Deneyim Karnesi, Follow-Up Raporu ve `.zip` yedek paylaşımı yapan **tüm 13 ekran çağrısı** `sharePositionOrigin` hesaplayan ortak [share_helper.dart](file:///c:/logbook/lib/core/utils/share_helper.dart) yapısına geçirildi. Böylece iPad cihazlarda `UIActivityViewController` popover çökmesi yaşanmaz.
3. **İzinler, Gizlilik Manifestosu ve Şifreleme:**
   - [Info.plist](file:///c:/logbook/ios/Runner/Info.plist): `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `CFBundleLocalizations` (`tr`, `en`) ve `ITSAppUsesNonExemptEncryption = false` (ihracat uyumu sorusunu otomatik geçer) hazır.
   - [PrivacyInfo.xcprivacy](file:///c:/logbook/ios/Runner/PrivacyInfo.xcprivacy): Apple Privacy Manifest kurallarına uygun `CrashData` + `UserDefaults` (`CA92.1`), `FileTimestamp` (`C617.1`), `DiskSpace` (`E174.1`) neden kodları eksiksiz tanımlı.
4. **Uygulama İkonu ve Açılış Ekranı:**
   - `1024×1024` iOS App Icon şeffaflık olmadan `24-bit RGB` PNG formatında ve `#021029` lacivert `LaunchScreen` tam uyumlu durumda.

---

## 2. Apple Developer & App Store Connect'te Tek Seferlik 3 Adım

1. **Bundle ID Oluşturma ([developer.apple.com](https://developer.apple.com/account/resources/identifiers/list)):**
   - **Certificates, Identifiers & Profiles → Identifiers → + → App IDs → App**
   - **Description:** `STAMP - Logbook Tracker`
   - **Bundle ID (Explicit):** `app.stamplogbook`
   - *(Özel ekstra capability işaretlemeye gerek yoktur; yerel bildirimler ve kamera/fotoğraf izinleri ekstra capability istemez).*
2. **App Store Connect'te Boş Uygulama Açma ([appstoreconnect.apple.com](https://appstoreconnect.apple.com/apps)):**
   - **Apps → + → New App**
   - **Platform:** `iOS` | **Name:** `STAMP - Logbook Tracker` | **Primary Language:** `Turkish` | **Bundle ID:** `app.stamplogbook` | **SKU:** `STAMP_LOGBOOK_001`
   - Oluşturduktan sonra **General → App Information** altındaki sayısal **`Apple ID`** numarasını not edin (isteğe bağlı, TestFlight sürüm numarasını otomatik artırmak için Codemagic ortam değişkenine yazabilirsiniz).
3. **Codemagic.io Üzerinde Çalıştırma:**
   - Projenizin kök dizinindeki [codemagic.yaml](file:///c:/logbook/codemagic.yaml) doğrudan kullanıma hazırdır (`ios-appstore-release` workflow'u).
   - Daha önce diğer uygulamanızı Codemagic üzerinden yayınladığınız için **App Store Connect API Key (`.p8`) entegrasyonunuz** zaten tanımlıdır:
     - Codemagic UI → **Team / Personal settings → Integrations → App Store Connect** altındaki mevcut entegrasyon adınıza bakın.
     - Adı `codemagic` ise hiçbir şey değiştirmenize gerek yoktur; farklıysa [codemagic.yaml](file:///c:/logbook/codemagic.yaml) içindeki `app_store_connect: codemagic` satırını o adla güncelleyin.
   - *(İsteğe bağlı ama önerilen)* Codemagic Uygulama Ayarları → **Environment variables** altına `APP_STORE_APPLE_ID` değişkenini eklerseniz her yeni derlemede Build Number TestFlight'taki son numaradan otomatik `+1` artırılır.
   - Ardından **Start new build → `ios-appstore-release`** seçin; `flutter build ipa --release` çalışır ve imzalı `.ipa` paketi otomatik **TestFlight**'a düşer.

---

## 3. App Store Connect Mağaza Vitrini ve Anket Cevapları

### A. Hazır Metinler & Görseller
- **TR & EN Mağaza Metinleri (`ios/fastlane/metadata/`):**
  - Türkçe: `name`, `subtitle`, `keywords` (`<=100`), `promotional_text`, `description`, `release_notes`
  - İngilizce: `ios/fastlane/metadata/en-US/`
- **Apple Ölçülerine Özel Ekran Görüntüleri (`docs/app-store/`):**
  - **iPhone 6.7" / 6.9" Display (`1290×2796`, 24-bit RGB):** [docs/app-store/tr/iphone_6_7_1290x2796](file:///c:/logbook/docs/app-store/tr/iphone_6_7_1290x2796) ve `en-US`
  - **iPad 13" Display (`2048×2732`, 24-bit RGB):** [docs/app-store/tr/ipad_13_2048x2732](file:///c:/logbook/docs/app-store/tr/ipad_13_2048x2732) ve `en-US`

### B. App Store Connect Alan & Anket Cevap Anahtarı
- **Primary Category:** `Productivity` *(Secondary: `Utilities`)*
- **Privacy Policy URL:** `https://stamplogbook.app/gizlilik`
- **Support URL / Marketing URL:** `https://stamplogbook.app`
- **Copyright:** `© 2026 STAMP Aviation Tools`
- **Age Rating:** Tüm içerik sorularına `None / No` → **`4+`**
- **Export Compliance:** `Info.plist` içinde `ITSAppUsesNonExemptEncryption = false` tanımlı olduğu için otomatik **`No`**.
- **App Privacy (Veri Gizliliği):**
  - **Do you or your third-party partners collect data from this app?** → **`Yes`**
    1. **Diagnostics → Crash Data:**
       - Linked to User's Identity: **No**
       - Used for Tracking: **No**
       - Purpose: **App Functionality** *(Firebase Crashlytics çökme kayıtları)*
    2. **Device ID *(Firebase Installations / App Check — AI kotası ve kötüye kullanım önleme için)*:**
       - Linked to User's Identity: **No**
       - Used for Tracking: **No**
       - Purpose: **App Functionality**
    - *Not:* Kullanıcının bakım kayıtları, hızlı notları ve fotoğrafları yalnızca kendi cihazında (`SQLite`) saklandığından buluta aktarılmaz; yalnızca kullanıcı **AI ile Tara** özelliğini kullanırsa seçilen belge fotoğrafı anlık/geçici olarak OCR ve ayrıştırma için işlenir ve saklanmaz.
- **App Review Information (İnceleme Notları):**
  - **Sign-In Required:** Kutucuğu **kaldırın** (*Uygulama tamamen çevrimdışıdır, giriş duvarı yoktur*).
  - **Review Notes kutusuna şunu yapıştırabilirsiniz:**
    > *STAMP - Logbook Tracker is a 100% offline-first digital aircraft maintenance logbook for B1/B2 maintenance engineers. No account or login is required to access any feature. Sample aircraft registrations (e.g., TC-JNA) or quick-pick templates can be created immediately inside the Logbook, Follow-Up, and Experience tabs. Camera/Photo Library access is solely used for scanning task card / ATL pages and attaching maintenance evidence photos on-device.*
