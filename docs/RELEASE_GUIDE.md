# STAMP — Play Store & App Store Yayın Kılavuzu (v1.2.0+3)

Bu kılavuz, STAMP (`com.shgm.logbook.logbook`) uygulamasının Google Play Store (`.aab`) ve Apple App Store (`.ipa`) için üretim imzalı dışa aktarım adımlarını özetler.

---

## 1. Google Play Store Export (Android `.aab`)

### 1.1 Upload Keystore Oluşturma (İlk Sefer)
```powershell
keytool -genkeypair -v `
  -keystore android/app/upload-keystore.jks `
  -storetype JKS `
  -keyalg RSA -keysize 2048 -validity 10000 `
  -alias upload
```

### 1.2 `android/key.properties` Yapılandırması
`android/key.properties.example` dosyasını `android/key.properties` olarak kopyalayıp gerçek değerleri girin (`.gitignore` içinde tanımlıdır, git'e eklemeyin):
```properties
storeFile=upload-keystore.jks
storePassword=<STORE_PASSWORD>
keyAlias=upload
keyPassword=<KEY_PASSWORD>
```

### 1.3 Üretim AAB ve Split APK Derleme
```powershell
flutter build appbundle --release --obfuscate --split-debug-info=build/debug-info
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/debug-info
```
- **Play Store yükleme dosyası:** `build/app/outputs/bundle/release/app-release.aab`
- **Sembol dosyaları:** `build/debug-info/` (Play Console App Bundle Explorer → ReTrace/Native debug symbols için saklayın)

### 1.4 Play App Signing ve App Check
1. Google Play Console'da **Play App Signing**'i etkinleştirin ve SHA-256 sertifika parmak izini Firebase Console → Project Settings → Android App bölümüne ekleyin.
2. Play Store yayını sonrasında `remote_config.json` içindeki `ai_app_check_enabled` değerini `true` olarak yayınlayın (`firebase deploy --only remoteconfig`), böylece Play Integrity doğrulaması aktifleşir.

---

## 2. Apple App Store Export (iOS `.ipa` — macOS Gerekir)

### 2.1 Firebase iOS Yapılandırması (`GoogleService-Info.plist`) ve Crashlytics
`slot-ddea5` Firebase projesi üzerinde iOS uygulaması (`1:487676215606:ios:2a3bf0f4972b5b568f3397`) kaydedilmiş, `ios/Runner/GoogleService-Info.plist` dosyası ve `lib/firebase_options.dart` gerçek iOS anahtarlarıyla güncellenmiştir. `firebase_crashlytics` SDK ve gizlilik beyanı (`ios/Runner/PrivacyInfo.xcprivacy`) projeye eklenmiştir.

macOS üzerinde Xcode projesini açtığınızda aşağıdaki son kontrolleri yapın:
- Gerekirse `flutterfire configure --project=slot-ddea5 --platforms=android,ios --ios-bundle-id=com.shgm.logbook.logbook` ile doğrulama yapabilirsiniz.
- Xcode'da **Runner** target altında `ios/Runner/GoogleService-Info.plist` dosyasının **Copy Bundle Resources / Target Membership** içinde yer aldığından emin olun.

### 2.2 Xcode İmza, Yetenekler ve Crashlytics dSYM
1. `ios/Runner.xcworkspace` dosyasını Xcode'da açın.
2. **Runner → Signing & Capabilities** altında Apple Developer **Team**'inizi seçin (`com.shgm.logbook.logbook`).
3. **App Attest** yeteneğini ekleyin (Firebase App Check için `AppleAppAttestWithDeviceCheckFallbackProvider` yapılandırılmıştır).
4. **Build Settings → Debug Information Format** ayarının Release için `DWARF with dSYM File` olduğunu ve `firebase_crashlytics` Pod/SPM dSYM yükleme Run Script adımının (`Crashlytics/run`) eklendiğini doğrulayın.
5. `ios/Runner/PrivacyInfo.xcprivacy` ve `ios/Runner/Info.plist` izin açıklamaları (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `ITSAppUsesNonExemptEncryption=false`) hazırdır.

### 2.3 Üretim IPA Derleme
```bash
flutter build ipa --release --obfuscate --split-debug-info=build/debug-info
```
- **App Store Connect yükleme:** Xcode Organizer veya `xcrun altool` / Apple Transporter ile `build/ios/ipa/*.ipa` dosyasını yükleyin.

---

## 3. Eski APK Dosyaları Notu
Proje kökünde önceki derlemelerden kalan `logbook-release.apk` ve `STAMP-release.apk` dosyaları kullanıcı artefaktı olarak korunmuştur; yeni yayın için yalnızca `build/app/outputs/bundle/release/app-release.aab` kullanılmalıdır.
