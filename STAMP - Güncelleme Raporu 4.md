# STAMP — Güncelleme Raporu 4

**Tarih:** 23 Kasım 2026  
**Proje:** STAMP (Uçak Bakım Teknisyeni OJT & Deneyim Kayıt Uygulaması)  
**Referans Dokümanlar:** `logbook — Proje Temel Raporu.md`, `STAMP_Guncelleme_Raporu_3.md`  
**Kapsam:** Follow-Up Sekme Mimarisi ve Hızlı Not Düzenlemesi, Excel İçe Aktarma Seçim ve Tarih Ayrıştırma İyileştirmeleri, İş Kartı Sadeleştirmesi, Ayarlar Hiyerarşisi ve Veri Temizliği, AI Tarama Otomatik Doldurma Akışı.

---

## Yönetici Özeti

Bu güncelleme paketi; sahadaki kullanım geri bildirimleri doğrultusunda **Follow-Up** modülündeki hızlı not ve arıza kayıtlarının net biçimde ayrıştırılmasını, **Excel İçe Aktarma** sürecindeki tarih okuma hatasının giderilip kullanıcıya manuel seçim kontrolü verilmesini, **Ayarlar** ekranındaki hızlı seçim listelerinin veri kirliliğinden arındırılmasını ve **AI ile Tara** özelliğinin gereksiz doğrulama adımlarından kurtarılarak doğrudan form doldurmasını hedeflemektedir.

---

## 1. Follow-Up Modülü: Sekme Yapısı ve Hızlı Not Düzenlemesi

Mevcut yapıda hızlı notlar ve detaylı arıza kayıtları aynı görünümde birbiriyle karışmakta ve detay ekranlarında yanlış form şablonları açılmaktadır. Follow-Up modülü aşağıdaki kurallara göre yeniden yapılandırılacaktır:

### 1.1. Alt Sekme (Bottom Tab) Sıralaması ve Ayrımı

Follow-Up modülünün alt gezinme çubuğundaki sekme sıralaması şu şekilde güncellenecektir:

> **`Notlar`** | **`Arızalar`** | **`Bölümler`** | **`Ara`**

* **`Notlar` Sekmesi (Ana Giriş Ekranı):**
  * Uygulama içerisindeki ana girişten ulaşılan "Notlar" ekranı **yalnızca Hızlı Notlar** için ayrılacaktır.
  * Sağ alt köşede yalnızca **`+ Not`** aksiyon butonu (FAB) yer alacak ve tıklandığında sadeleştirilmiş **Hızlı Not Ekleme** ekranını açacaktır.
* **`Arızalar` Sekmesi (Eski "Takip" Ekranı):**
  * Önceki "Takip" sekmesi **`Arızalar`** olarak adlandırılacak ve **yalnızca Arıza Kayıtlarını** listeleyecektir.
  * Sağ alt köşede yalnızca **`+ Arıza`** aksiyon butonu (FAB) yer alacak ve tıklandığında detaylı **Arıza Kayıt Ekleme** ekranını açacaktır.
  * *Not:* Notlar ve Arızalar ayrı sekmelere bölündüğü için aynı ekranda çift FAB (`+ Not` ve `+ Arıza`) gösterilmeyecek; her sekme yalnızca kendi oluşturma butonunu barındıracaktır.
* **`Bölümler` Sekmesi:**
  * Mevcut yapısı korunacaktır. ATA Chapter başlıkları altında gruplanmış şekilde hem **Hızlı Notlar** hem de **Arızalar** bir arada görüntülenecektir.
* **`Ara` Sekmesi:**
  * Tüm hızlı notlar ve arıza kayıtları üzerinde ortak arama yapılmasını sağlar.

### 1.2. Hızlı Not Detay / Düzenleme Ekranı Hata Düzeltmesi

* **Mevcut Hata:** `Bölümler` sekmesi üzerinden mevcut bir Hızlı Not kaydına dokunulduğunda yanlışlıkla arıza şablonu açılmakta; ekranda *"Belirti"*, *"Yapılan İş"* alanları ve *"Hızlı Not Ekleme"* butonu görünmektedir.
* **Çözüm:** Bir Hızlı Not kaydına tıklandığında açılan görüntüleme/düzenleme ekranı arıza alanlarından tamamen arındırılacak; yalnızca Hızlı Not veri modeline ait olan şu alanları içerecektir:
  1. **Chapter** (ATA Chapter bilgisi)
  2. **Alt Başlık**
  3. **Notun Kendisi** (Serbest metin alanı)

---

## 2. Excel İçe Aktarma (Import) İyileştirmeleri ve Tarih Hatası Çözümü

Excel'den toplu iş aktarma ekranının kullanıcı kontrolünü artırmak, görsel kalabalığı azaltmak ve tarih sütunundaki okuma problemini çözmek için aşağıdaki güncellemeler yapılacaktır:

### 2.1. Üstteki "Eksik Veri Raporu" Bloğunun Kaldırılması

* İçe aktarma ekranının üst kısmında yer alan genel **Eksik Veri Raporu** özeti kaldırılacaktır.
* Ekranın hemen altındaki listede her bir iş satırı (item) bazında eksik olan alanlar zaten doğrudan işaretlendiği için üstteki özet bloğu bilgi tekrarına ve gereksiz dikey alan kaybına neden olmaktadır.

### 2.2. Logbook Eşleşmelerinde Kullanıcı Seçim Kontrolü (Checkbox / Tik)

* **Mevcut Durum:** Excel analizi tamamlandıktan sonra sistem Logbook'a eklenecek işleri otomatik olarak kendisi seçmekte ve kullanıcının müdahalesine izin vermemektedir.
* **Yeni Davranış:**
  * Eşleşme listesindeki her bir öğenin yanına interaktif bir **seçim kutusu (checkbox / tik)** eklenecektir.
  * Kullanıcı analiz sonrasında istediği öğenin tikini kaldırarak Logbook'a yazılmasını engelleyebilecek veya dilediği öğeyi işaretleyerek aktarıma dahil edebilecektir.
  * Aktarılacak toplam iş sayısı kullanıcının yaptığı seçimlere göre anlık olarak güncellenecektir.

### 2.3. Aksiyon Butonu Tipografi ve Satır Düzeni İyileştirmesi

* **`"Onaylananları Logbook'a Yaz"`** butonunun içerisindeki metin şu an aşırı büyük font ve kalınlık nedeniyle 4 satıra taşmakta ve buton yüksekliğini bozmaktadır.
* **Düzeltme:** Buton metninin yazı tipi boyutu (`fontSize`) ve kalınlığı (`fontWeight`) küçültülecek, yatay iç boşluklar (`padding`) optimize edilerek metnin **en fazla 2 satırda** dengeli ve okunaklı biçimde görünmesi sağlanacaktır.

### 2.4. Excel Tarih (`Date`) Sütununun Okunamama Nedeninin Teknik Analizi ve Çözümü

Örnek Excel dosyasında diğer tüm sütunlar (tescil, istasyon, iş tanımı vb.) doğru ayrıştırılırken **tarih bilgisinin okunamamasının** altında yatan teknik nedenler tespit edilmiş ve çözümü planlanmıştır:

* **Kök Nedenler:**
  1. **Excel Seri Numarası (Serial Date) Formatı:** Excel, tarih hücrelerini metin olarak değil `1900` takvim tabanlı sayısal değerler (ör. `22/11/2026` yerine `46348` veya saat bilgisiyle `46348.54`) olarak saklar. Mevcut ayrıştırıcı (parser) yalnızca `String` tipindeki değerleri okuduğu için sayısal tarih hücrelerini boş/geçersiz saymaktadır.
  2. **Tarih Biçimi Çeşitliliği:** Havacılık kayıtlarında yaygın kullanılan `DD/MM/YY`, `DD.MM.YYYY` veya metin ay içeren `22-NOV-2026` formatları, yalnızca ISO (`YYYY-MM-DD`) formatını bekleyen parser tarafından reddedilmektedir.
  3. **Sütun Başlığı Varyasyonları:** Excel'de sütun başlığının `Date (DD/MM/YY)`, `Tarih` veya `Completion Date` gibi farklı adlarla yer alması durumunda başlık eşleşmesi kaçırılabilmektedir.

* **Uygulanacak Teknik Çözüm:**
  * Excel okuma servisine çok katmanlı bir **Tarih Çözümleyici (Date Parser)** eklenecektir:
    1. Hücre değeri sayısal (`int` veya `double`) ise Excel Epoch (`1899-12-30` + tam gün sayısı) formülüyle doğrudan `DateTime` nesnesine dönüştürülecektir.
    2. Hücre değeri metin (`String`) ise başındaki/sonundaki boşluklar ve tek tırnak (`'`) temizlendikten sonra `DD/MM/YY`, `DD/MM/YYYY`, `DD.MM.YYYY`, `DD-MM-YYYY`, `DD-MMM-YYYY` ve `YYYY-MM-DD` formatlarının tamamını tanıyan esnek ayrıştırıcı çalıştırılacaktır.
    3. Sütun başlığı algılamasında büyük/küçük harf duyarsız olarak `date` ve `tarih` anahtar kelimelerini içeren tüm başlıklar otomatik eşleştirilecektir.

---

## 3. İş Kartlarında Sadeleştirme (Logbook & Experience)

* **Değişiklik:** Hem **Logbook** hem de **Experience** ekranlarında listelenen her bir iş kaydının altında yer alan **`"Follow-Up Notu Oluştur"`** butonu kaldırılacaktır.
* **Gerekçe:** İş listelerinde görsel karmaşaya yol açması ve sahadaki kullanım akışında düşük öncelikli bir kısayol olması nedeniyle kaldırılarak kart arayüzü sadeleştirilecektir. Not ve arıza ekleme işlemleri doğrudan **Follow-Up** modülü üzerinden yapılacaktır.

---

## 4. Ayarlar (Settings) Ekranı Sıralaması ve Hızlı Seçim Veri Temizliği

### 4.1. Bölüm Sıralamasının Güncellenmesi

Ayarlar ekranındaki kutuların dikey sıralaması kullanım önceliğine göre şu şekilde düzenlenecektir:

1. **Kullanıcı Bilgileri** *(En üstte yer alacak)*
2. **Kayıtlı Hızlı Seçimler** *(Hemen altında yer alacak)*
3. Diğer ayar grupları (Eğitim/Şirket Bilgileri, Excel İçe Aktarma, Yedekleme vb.)

### 4.2. Kayıtlı Hızlı Seçimler Veri Kirliliği Çözümü ve Maksimum 5 Öğe Kuralı

* **Mevcut Sorun:** Excel içe aktarma veya otomatik öğrenme (lookup) mekanizması sırasında sütun başlıkları ve alakasız metinler (`'chapter name'`, `'date'`, `'license no'` vb.) **Location** ve **Uçak Tescili (Registration)** gibi hızlı seçim kutularına kaydedilmiş ve listeler kontrolsüz şekilde uzamıştır.
* **Uygulanacak Kurallar ve Çözüm:**
  1. **Maksimum 5 Öğe Sınırı:** Kayıtlı Hızlı Seçimler altındaki her bir kategori kutusunda (Location, A/C Type, Registration, Onaylayıcılar) **en fazla 5 adet** hızlı seçim örneği bulunacaktır. Yeni bir geçerli değer kaydedildiğinde en eski kullanılmayan kayıt listeden düşürülecek veya kullanıcı mevcut 5 öğeyi düzenleyebilecektir.
  2. **Sütun Başlığı ve Geçersiz Veri Filtresi (Kara Liste):** Hızlı seçim havuzuna otomatik kayıt eklenirken;
     * Excel sütun başlığı niteliğindeki ifadeler (`chapter name`, `chapter`, `date`, `license no`, `licence no`, `location`, `registration`, `a/c type`, `task`, `supervisor`, `no`, `sign` vb. — büyük/küçük harf duyarsız),
     * Alan formatına uymayan aşırı uzun metinler (örneğin Location için 4 karakterden uzun anlamsız ifadeler)
     otomatik olarak engellenecek ve havuza alınmayacaktır.
  3. **Mevcut Veritabanı Temizliği (Data Migration):** Güncelleme yayınlandığında mevcut yerel veritabanındaki `Lookup` tablosu taranacak; yukarıdaki kara listeye uyan hatalı kayıtlar silinecek ve her kategori en güncel geçerli **5 öğeye** indirgenecektir.

---

## 5. "AI ile Tara" (OCR / Task Card Tarama) Otomatik Doldurma Akışı

* **Mevcut Sorun:** AI ile tarama özelliği task card üzerindeki bilgileri doğru biçimde tespit etmesine rağmen, her tarama sonrasında kullanıcıya *"Belgeden kontrol et"* uyarısı çıkarmakta; kullanıcı bu uyarıya dokunduğunda ise belge görseli üzerinde ilgili alanı vurgulayarak gösterememektedir. Bu durum hem gereksiz bir adım yaratmakta hem de çalışmayan bir görsel önizleme beklentisi doğurmaktadır.
* **Yeni İşleyiş:**
  1. **Doğrudan Otomatik Doldurma:** Tarama motoru belgeyi analiz ettikten sonra okuduğu alanları (Tescil, Tarih, Referans No, Uçak Tipi vb.) kullanıcıyı ekstra bir kontrol ekranıyla bekletmeden **doğrudan ilgili form kutucuklarına dolduracaktır**.
  2. **Yalnızca Yüksek Şüphe Durumunda Uyarı:** *"Belgeden kontrol et"* uyarısı standart taramalarda tamamen kaldırılacak; **yalnızca** yapay zeka modelinin güven skoru (confidence score) kritik eşiğin altında kaldığında veya okunan değer beklenen formatla uyuşmadığında (ör. bulanık görsel, eksik karakter) bilgilendirme amaçlı gösterilecektir.

---

## Özet Kontrol Listesi (Geliştirme Takibi)

| Modül | Yapılacak Değişiklik | Öncelik |
| :--- | :--- | :---: |
| **Follow-Up** | Alt sekmeleri `Notlar`, `Arızalar`, `Bölümler`, `Ara` olarak sırala; `Notlar`da sadece `+ Not`, `Arızalar`da sadece `+ Arıza` göster. | Yüksek |
| **Follow-Up** | `Bölümler` altından açılan Hızlı Not detayında yalnızca `Chapter`, `Alt Başlık` ve `Notun Kendisi` alanlarını göster. | Yüksek |
| **Excel Import** | Üstteki genel "Eksik Veri Raporu"nu kaldır; eşleşen Logbook öğelerine manuel seçim kutusu (checkbox) ekle. | Yüksek |
| **Excel Import** | `"Onaylananları Logbook'a Yaz"` buton metnini küçülterek 2 satıra sığdır; Excel Serial Date ve farklı tarih formatlarını destekle. | Yüksek |
| **İş Kartları** | Logbook ve Experience iş kartlarının altındaki `"Follow-Up Notu Oluştur"` butonunu kaldır. | Orta |
| **Ayarlar** | `Kullanıcı Bilgileri` kutusunu en üste, `Kayıtlı Hızlı Seçimler` kutusunu hemen altına al. | Orta |
| **Ayarlar** | Hızlı seçimleri kategori başına maks. 5 öğe ile sınırla; `'chapter name'`, `'date'`, `'license no'` gibi kirli verileri temizle ve filtrele. | Yüksek |
| **AI Tarama** | Başarılı taramalarda *"Belgeden kontrol et"* uyarısını kaldırıp alanları doğrudan doldur; uyarıyı yalnızca düşük güven skorlu durumlara sınırla. | Yüksek |