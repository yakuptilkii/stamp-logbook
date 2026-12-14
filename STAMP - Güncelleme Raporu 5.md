# STAMP — Güncelleme Raporu 5

**Tarih:** 29 Kasım 2026

**Proje:** STAMP (Uçak Bakım Teknisyeni OJT & Deneyim Kayıt Uygulaması) & Tanıtım Web Sitesi

**Referans Dokümanlar:** `logbook — Proje Temel Raporu.md`, `STAMP_Guncelleme_Raporu_3.md`, `STAMP_Guncelleme_Raporu_4.md`, `STAMP_Web_Site_Guncelleme.md`

**Kapsam:** Defter Denetçisi (Pre-Audit Check), Uçak Hafızası (Tail Memory), Tek Sayfalık Deneyim Karnesi (PDF/Görsel), Logbook İlerleme Arayüz Düzeltmesi, Yeni Logo & APK İkon Güncellemesi, KVKK/Gizlilik Yönlendirmesi ve Web Sitesi Güncellemeleri.

## Yönetici Özeti

Bu güncelleme paketi, STAMP uygulamasını yalnızca bir kayıt aracı olmaktan çıkararak teknisyenlere **başvuru öncesi denetim güvencesi**, **uçak bazlı arıza hafızası** ve **kariyer/CV süreçlerinde kullanılabilir profesyonel çıktı** sunan bir saha asistanına taşımayı hedefler. Aynı zamanda arayüz sıkışıklıklarını giderir, son seçilen kurumsal logoyu hem yeni `.apk` derlemesinin uygulama ikonuna hem de uygulama içi tüm ekranlara yansıtır; KVKK/Gizlilik uyumluluğuyla birlikte tanıtım web sitesini tüm yeni özelliklerle senkronize eder.

## 1. Başvuru Öncesi "Defter Denetçisi" (Pre-Audit Check)

SHGM / kurum OJT teslimi öncesinde teknisyenin reddedilme kaygısını ortadan kaldırmak amacıyla **Logbook → Defter** ekranına kapsamlı bir otomatik denetim mekanizması eklenecektir.

### 1.1. Otomatik Tarama ve Kural Seti

Denetçi, defterdeki tüm **aktif kayıtları**, ek işleri ve profil/eğitim kapak verilerini tamamen cihaz içinde (offline) tarayarak aşağıdaki sorunları tespit eder:

| Kontrol Kategorisi | Tespit Edilecek Hata / Tutarsızlık | Şiddet Seviyesi | 
| ----- | ----- | ----- | 
| **Eğitim Tarih Aralığı Dışı** | `TrainingInfo` altında tanımlı eğitim başlangıç tarihinden önce veya bitiş tarihinden sonra girilmiş iş kayıtları. | Yüksek (Kritik) | 
| **Aynı Gün Farklı İstasyon Çakışması** | Aynı takvim gününde iki farklı havalimanında/istasyonda (ör. `IST` ve `SAW`) yapılmış görünen aktif kayıtlar. | Yüksek (Kritik) | 
| **Mükerrer Referans Numarası** | Aynı `Maintenance Record Reference` (iş emri / task card no) değerinin farklı satırlarda veya aynı işte tekrarlanması. | Orta (Uyarı) | 
| **Kapak Bilgi Eksikleri** | Defter kapağı için kritik olan alanların boş kalması (Ad Soyad, Doğum Tarihi, Lisans No/Kategorisi, Kuruluş Adı, Onay No, Eğitim Başlangıç/Bitiş Tarihi). | Orta (Uyarı) | 
| **Eksik Zorunlu Kayıt Alanı** | Excel içe aktarma sonrası tamamlanmamış tarih, tescil, uçak tipi veya onaylayıcı bilgisi bulunan aktif kayıtlar. | Yüksek (Kritik) | 

### 1.2. Hazırlık Skoru ve Etkileşimli Kontrol Listesi

* Analiz tamamlandığında üstte net bir özet kartı ve hazırlık yüzdesi gösterilir:
  > *Örnek:* **"Defterin %95 hazır — Teslim öncesi şu 2 tarih çakışmasını ve 1 eksik kapak bilgisini düzelt."**

* Tespit edilen her bulgu, anlaşılır bir kontrol listesi (checklist) halinde sıralanır.

* Kullanıcı listedeki herhangi bir hataya dokunduğunda **doğrudan ilgili iş kaydının düzenleme ekranına** veya **Ayarlar → Kullanıcı/Eğitim Bilgileri** ekranına yönlendirilir.

* Tüm kritik sorunlar çözüldüğünde yeşil onay rozeti ile **"Defterin teslim için hazır ✓"** mesajı görüntülenir.

### 1.3. Konum ve Tetikleme Akışı (Logbook → Defter)

1. **Manuel Analiz Butonu:** `Logbook` penceresindeki `Defter` sekmesine belirgin bir **"Defteri Denetle (Pre-Audit)"** butonu eklenecektir. Kullanıcı istediği her an güncel defter durumunu analiz edip iyileştirme önerilerini görebilecektir.

2. **Dışa Aktarım Öncesi Akıllı Hatırlatma:** Kullanıcı **"Deftere Dönüştür"** veya **"Yapılan İşleri İndir"** butonuna bastığında, dışa aktarım başlamadan önce hafif bir onay penceresi açılacaktır:
   * *Mesaj:* **"Excel çıktısı almadan önce defterini kontrolden geçirmek ister misin?"**
   * *Aksiyonlar:* **`Önce Denetle`** *(birincil aksiyon)* | **`Doğrudan İndir`** *(ikincil aksiyon — kullanıcıyı engellemez)*

## 2. Uçak Tescili Bazlı "Uçak Hafızası" (Tail Memory)

Follow-Up modülünde biriken saha tecrübesinin yalnızca sistem (ATA Chapter) bazında değil, doğrudan uçak bazında da erişilebilir olması için **Uçak Hafızası (Tail Memory)** özelliği eklenecektir.

### 2.1. Kayıt Formlarında Tescil Desteği

* **Arıza Kayıtları** ve **Hızlı Notlar** oluşturma/düzenleme formlarına, Kayıtlı Hızlı Seçimler havuzundan tek dokunuşla seçilebilen (veya serbest girilebilen, otomatik büyük harf) **Uçak Tescili (`Registration`, ör. `TC-JNA`)** alanı eklenecektir.

* Hızlı Not formunda tescil alanı **isteğe bağlı** olarak tutulur; böylece genel sistem notları tescilsiz de hızla eklenebilir, uçağa özel notlar ise tescille etiketlenebilir.

### 2.2. Tescile Göre Filtreleme ve Geçmiş Görünümü

* **Follow-Up** ekranında (`Notlar`, `Arızalar` ve `Ara` sekmelerinde) hızlı bir **Tescil Filtresi (Tail Filter)** sunulacaktır.

* Hangara aynı uçak tekrar geldiğinde teknisyen tescili seçerek veya yazarak (`TC-JNA`), o uçağa ait geçmişte kaydedilmiş tüm arıza belirtilerini, uygulanan çözümleri ve hızlı notları kronolojik bir akışta (yeniden eskiye) tek ekranda görebilecektir:
  > *Kullanım Senaryosu:* Teknisyen `TC-JNA` tescilini seçtiğinde *"Bu uçakta geçen ay ATA 32 kapak sensörü arızasını şu şekilde çözmüştük"* bilgisini saniyeler içinde görüntüler.

## 3. Tek Sayfalık "Deneyim Karnesi" (Kariyer Özeti)

Teknisyenin uygulama içinde biriktirdiği **Experience** (deneyim) havuzunu iş görüşmelerinde, kurum içi değerlendirmelerde veya CV ekinde profesyonel bir belge olarak sunabilmesi için **Tek Sayfalık Deneyim Karnesi** özelliği eklenecektir.

### 3.1. Konum ve Oluşturma Akışı

* **Konum:** **Ayarlar (Settings)** ekranına **"Deneyim Karnesi Oluştur (Kariyer Özeti)"** butonu eklenecektir.

* **Önizleme ve Paylaşım:** Butona dokunulduğunda cihaz içindeki güncel Experience verileriyle tek sayfalık karne anında derlenir, kullanıcıya önizleme gösterilir ve sistem paylaşım menüsü üzerinden **PDF** veya **yüksek çözünürlüklü görsel (PNG)** olarak kaydedilip paylaşılabilir.

### 3.2. Belge İçeriği ve Tasarım Kuralları

Karne, A4 dikey tek sayfa düzeninde, STAMP'ın yeni logosunu ve modern havacılık tasarım dilini taşıyacak şekilde aşağıdaki bloklardan oluşur:

1. **Üst Bilgi (Header):** Teknisyenin Adı Soyadı, Lisans Kategorisi (`B1 / B2`), toplam deneyim tarih aralığı ve yeni STAMP logosu/filigranı.

2. **Özet Metrik Kartları (KPI):**
   * **Toplam Kayıtlı İş Sayısı** (Experience havuzu toplamı)
   * **Çalışılan Farklı Uçak Tipi Sayısı** ve **Toplam Farklı Tescil Sayısı**
   * **Aktif Çalışılan Chapter Sayısı**

3. **Çalışılan Uçak Tipleri Dağılımı:** Her bir `A/C Type` üzerinde yapılan iş sayısı ve oransal dağılımı (temiz rozet/etiket veya yatay bar görünümü).

4. **En Yoğun Tecrübe Kazanılan İlk 5 ATA Chapter Grafiği:** Teknisyenin en çok iş gerçekleştirdiği ilk 5 ATA Chapter'ı (ör. `ATA 32 Landing Gear`, `ATA 29 Hydraulics`, `ATA 24 Electrical Power` vb.) iş sayısı ve yüzdesiyle gösteren görsel çubuk grafiği.

5. **Gizlilik Koruması:** Kurum içi hassas iş emri numaraları (`Maintenance Record Reference`) veya onaylayıcı isimleri varsayılan olarak bu kariyer özetine yazılmaz; yalnızca istatistiksel yetkinlik ve deneyim özeti paylaşılır.

## 4. Logbook İlerleme Ekranı Arayüz İyileştirmesi

* **Mevcut Sorun:** `Logbook` penceresindeki `İlerleme` sekmesinde **"Chapter bazında doluluk"** metni ile sağındaki **"ATA Sırası"** ve **"En Eksik"** sıralama butonları tek satıra sıkışmakta; dar ekranlarda metin taşmasına ve dokunma alanı daralmasına yol açmaktadır.

* **Uygulanacak Düzen:**
  1. **"Chapter Bazında Doluluk"** ifadesi üstte tek başına net bir **bölüm başlığı (section header)** olarak konumlandırılacaktır.
  2. **"ATA Sırası"** ve **"En Eksik"** sıralama butonları başlığın **hemen altındaki yeni satırda**, tam genişliğe yayılan veya dengeli hizalanmış rahat dokunulabilir (en az `48 dp` yükseklik) seçim butonları (segmented control) olarak yerleştirilecektir.

## 5. Yeni Logo ve Uygulama İkonu (.APK) Güncellemesi

Son seçilen STAMP logosu, uygulama genelinde tam marka tutarlılığı sağlayacak şekilde hem işletim sistemi ikonlarına hem de uygulama içi tüm görsel bileşenlere uygulanacaktır.

### 5.1. İşletim Sistemi İkonu ve APK Derlemesi

* **Android Launcher & Adaptive Icon:** Yeni STAMP logosu tüm Android çözünürlük klasörleri (`mipmap-mdpi`, `hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi`) ve `Adaptive Icon` (foreground + background katmanları) için yeniden üretilecektir.

* **iOS & Splash Screen:** iOS `AppIcon` seti ve uygulama açılış ekranı (Native Splash Screen) yeni logo ile güncellenecektir.

* **Doğrulama Kriteri:** Bir sonraki `.apk` çıktısı cihaza kurulduğunda ana ekranda, uygulama çekmecesinde ve son uygulamalar görünümünde doğrudan **yeni STAMP ikonu** görüntülenecektir.

### 5.2. Uygulama İçi Eski Logoların Temizlenmesi

* Proje içerisindeki eski logo asset dosyaları kaldırılacak; **Onboarding (karşılama)**, **üst çubuk / başlık**, **Ayarlar → Hakkında** ekranı, **Deneyim Karnesi PDF şablonu** ve varsa boş durum (empty state) görsellerindeki tüm eski logolar yeni STAMP logosuyla değiştirilecektir.

## 6. Ayarlar Ekranına KVKK ve Gizlilik Politikası Yönlendirmesi

* **Ayarlar** ekranının alt bölümüne (Hakkında / Yasal Bilgilendirme grubuna) **"KVKK ve Gizlilik Politikası"** menü öğesi eklenecektir.

* Kullanıcı bu seçeneğe dokunduğunda, cihazın varsayılan tarayıcısı veya uygulama içi tarayıcı (Custom Tabs / SFSafariViewController) üzerinden **STAMP resmi web sitesindeki KVKK & Gizlilik sayfasına** yönlendirilecektir.

* *Tasarım Notu:* Uygulamanın yerel-öncelikli (offline) yapısına uygun olarak, internet bağlantısı olmadığı durumlarda kısa bir özet bilgilendirme mesajı (*"Kayıtlarınız ve fotoğraflarınız yalnızca cihazınızda saklanır; tam metin için internet bağlantısı gereklidir."*) gösterilecektir.

## 7. Tanıtım Web Sitesi Güncellemeleri

Mobil uygulamaya eklenen yeni yetenekler ve yasal gereksinimler doğrultusunda tanıtım web sitesinde (`STAMP_Web_Site_Guncelleme.md` kapsamı) aşağıdaki güncellemeler yapılacaktır:

### 7.1. Yeni Özelliklerin Web Sitesine Eklenmesi

* **Logbook Sayfası (`/logbook`) & Ana Sayfa:** **"Defter Denetçisi (Pre-Audit Check)"** özelliği yeni bir vitrin bölümü olarak eklenecektir. Örnek denetim ekranı mockup'ı (hazırlık yüzdesi + çakışma/eksik kontrol listesi) ile teknisyenlere *"Başvurudan önce hatalarını yakala"* mesajı verilecektir.

* **Follow-Up Sayfası (`/follow-up`):** **"Uçak Hafızası (Tail Memory)"** özelliği eklenecektir. Tescil bazlı (`TC-JNA`) filtreleme ve geçmiş arıza çözümlerine anında erişim senaryosu interaktif görselle anlatılacaktır.

* **Experience Sayfası (`/experience`) & Ana Sayfa:** **"Tek Sayfalık Deneyim Karnesi (Kariyer Özeti)"** özelliği, örnek bir tek sayfalık PDF karne önizlemesiyle (toplam iş, uçak tipleri, ilk 5 ATA Chapter grafiği) tanıtılacaktır.

* **Marka Güncellemesi:** Web sitesi navbar logosu, favicon, footer logosu ve Open Graph (paylaşım) görselleri son seçilen yeni STAMP logosuyla güncellenecektir.

### 7.2. KVKK, Gizlilik Politikası ve Yasal Bilgilendirme Bölümü

* Web sitesine mobil uygulamanın Ayarlar ekranından da doğrudan erişilebilecek net URL'lere sahip yasal sayfalar eklenecektir:
  * **`/gizlilik` (Gizlilik Politikası):** Verilerin yerel SQLite veritabanında tutulması, task card fotoğraflarının cihaz dışına çıkmaması, AI tarama sırasında yalnızca ilgili görselin geçici olarak işlenmesi ve üçüncü taraflarla paylaşılmaması esaslarını açıklar.
  * **`/kvkk` (KVKK Aydınlatma Metni):** 6698 sayılı Kişisel Verilerin Korunması Kanunu kapsamında veri sorumlusu bilgileri, işlenen veri kategorileri, saklama yöntemi ve kullanıcı haklarını içerir.
  * **`/kullanim-kosullari` (Kullanım Koşulları):** Uygulamanın kişisel takip/hazırlık aracı olduğu, resmi OJT/SHGM çıktılarındaki ıslak imza ve doğruluk sorumluluğunun kullanıcıya ait olduğu bilgisini netleştirir.

* Tüm bu sayfalara web sitesinin **Footer (Alt Bilgi)** alanından tek tıkla ulaşılacaktır.

## 8. Geliştirme ve Teslimat Kontrol Listesi

| Modül / Platform | Görev Tanımı | Öncelik | 
| ----- | ----- | ----- | 
| **Logbook / Defter** | `Defter Denetçisi (Pre-Audit Check)` analiz motorunu (tarih aralığı, aynı gün farklı istasyon, kapak eksikleri, mükerrer ref) ve sonuç ekranını geliştir. | Yüksek | 
| **Logbook / Defter** | Defter ekranına `Defteri Denetle` butonunu ekle; Excel indirme öncesi *"Önce kontrolden geçirmek ister misin?"* onay penceresini bağla. | Yüksek | 
| **Follow-Up** | Hızlı Not ve Arıza kayıtlarına tescil (`Registration`) desteği ve `Uçak Hafızası (Tail Memory)` tescil filtresini ekle. | Yüksek | 
| **Ayarlar / Experience** | `Deneyim Karnesi Oluştur` butonunu ekle; tek sayfalık PDF/PNG (toplam iş, uçak tipleri, ilk 5 ATA Chapter grafiği) üretimini tamamla. | Yüksek | 
| **Logbook / İlerleme** | `Chapter Bazında Doluluk` başlığını üst satıra al; `ATA Sırası` ve `En Eksik` butonlarını hemen alt satıra yerleştir. | Orta | 
| **Marka / APK** | Yeni STAMP logosunu Android/iOS launcher ikonu, splash screen ve uygulama içi tüm eski logo alanlarına uygula; yeni `.apk` build'inde doğrula. | Yüksek | 
| **Ayarlar (Yasal)** | `KVKK ve Gizlilik Politikası` butonunu ekleyip web sitesindeki ilgili yasal sayfaya yönlendir. | Orta | 
| **Web Sitesi** | `Defter Denetçisi`, `Uçak Hafızası`, `Deneyim Karnesi` özelliklerini ve yeni logoyu siteye ekle; `/kvkk`, `/gizlilik` ve `/kullanim-kosullari` bölümlerini yayına al. | Yüksek | 
