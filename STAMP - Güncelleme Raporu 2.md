# STAMP — Güncelleme Raporu 2: Orijinal B1.1 defterine geçiş

Nov 11, 2026 · @Yakup

## 1. Özet

B1 Logbook modülü artık orijinal \*\*“B1.1 Temel Bakım Deneyimi Kayıt Defteri”\*\*ni temel alıyor. Orijinal dosya 27 sayfalık bir PDF; iş listesi dosyadan programla çıkarıldı ve bu raporun 8. bölümünde tam olarak yer alıyor.

| Konu | Şu an (OJT formundan) | Orijinal defter |
| --- | --- | --- |
| Chapter | 46 | **50** |
| İş | 441 | **465** |
| İşlem türü | Yok | Her işte 6 türden biri hazır işaretli |
| Kayıt alanları | 6 | 8: **Bakımın Tipi** ve **Zaman (Saat)** eklendi |
| Trainee sütunu, kapak | Var | Yok |
| Ek iş bölümü | Var | Yok |
| Çıktı | Kendi Excel şablonumuz | Orijinal PDF'in üzerine yazılmış PDF + yeniden kurulan Excel |

**Bu raporla teslim edilen dosyalar:**

1. `catalog_b1_v2.json` — uygulamanın yeni B1 kataloğu: 50 chapter, 465 iş, işlem türleri, her işin PDF ve Excel'deki yeri.
2. `B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri_sablon.xlsx` — orijinalden yeniden kurulan boş Excel şablonu, 27 sayfa.
3. `B1.1_ornek_dolu_defter_DENEME.pdf` — orijinal PDF'in uydurma verilerle doldurulmuş denemesi.

**Export sorununun çözümü:** Excel dosyası bulunamadığı için iki yol denendi ve ikisi de çalıştı. Tam defter, orijinal PDF'in üzerine yazılarak birebir üretilebiliyor. Excel isteyenler için şablon yeniden kuruldu; sayfa sonları orijinalle aynı. Excel şablonu Microsoft Excel'de henüz kontrol edilmedi (Bölüm 5).

## 2. Orijinal defterin yapısı

**Kaynak:** “Tablo 1: B1.1 Temel Bakım Deneyimi Kayıt Defteri”, 27 sayfa, A4 yatay PDF. Dosya tarama değil; metni ve çizgileri doğrudan okunabiliyor. Bu yüzden iş listesi elle yazılmadı, dosyadan programla çıkarıldı.

### Sayfa düzeni

- Her sayfada aynı başlık: sol üstte “Tablo 1: B1.1 Temel Bakım Deneyimi Kayıt Defteri”, altında iki satırlık gri sütun başlığı.
- Sayfa altında “Sayfa X / 27”.
- **Kapak, kişisel bilgi alanı, ek iş bölümü ve değerlendirme sayfası yok.** Defter sadece bu tablodan oluşuyor. Teknisyenin adı hiçbir sayfada yazmıyor.
- Chapter başlıkları gri bantlı satır: `05-00 Time limits/Maintenance checks`. İş numarası her chapter'da 1'den başlıyor.
- 71-00'dan önce sarı bantlı bir ara başlık var: **“Turbine Engines”**.
- Sıralama ATA sırasıyla gidiyor, tek istisna: **61-00 Propeller en sonda**, 84-00'dan sonra.
- Sayfa başına 15–18 iş satırı. Chapter'lar sayfa ortasında bölünebiliyor.

### Sütunlar

| # | Sütun | Kaynağı | Not |
| --- | --- | --- | --- |
| 1 | İşlem Sayısı | Katalog | Chapter içi sıra no |
| 2 | Chapter No | Katalog | Sadece chapter başlık satırında dolu; iş satırlarında boş |
| 3 | Yapılan İşlem | Katalog | İngilizce iş açıklaması, en fazla iki satır |
| 4–9 | İşlem Türü (6 kutu) | Katalog | Her işte bir kutuda hazır “x” |
| 10 | Tarih (GG/AA/YY) | Kayıt |  |
| 11 | Yer | Kayıt |  |
| 12 | Hava Aracı veya Komp. Tipi | Kayıt | Dar sütun |
| 13 | Hava Aracı Kuyruk / Komp. Seri No | Kayıt | Dar sütun |
| 14 | Bakımın Tipi | Kayıt | **Uygulamada şu an yok** |
| 15 | Zaman (Saat) | Kayıt | **Uygulamada şu an yok** |
| 16 | Bakım kayıt referansı | Kayıt |  |
| 17 | Onaylayıcı Personel (Mühür & İmza) | Kayıt | Uygulama adı yazar, mühür ve imza elle |

Mevcut uygulamadaki “Trainee Name & Signature” sütunu bu defterde yok.

### İşlem türleri

Her iş, altı türden birine hazır işaretli. Dağılım:

| İşlem türü | İş sayısı |
| --- | --- |
| Söküm/Takım | 144 |
| Kontrol | 97 |
| Test/Ayar | 88 |
| Yer işlemleri | 86 |
| Arıza giderme | 26 |
| Tamir/MEL | 23 |
| İşaretsiz | 1 |
| **Toplam** | **465** |

### Orijinaldeki tutarsızlıklar

Katalog orijinalle birebir aynı tutulacak; aşağıdakiler düzeltilmeyecek, sadece bilinmesi için not edildi.

- **25-00 / 15 “Check cargo compartment integrity”** işinin hiçbir işlem türü kutusu işaretli değil. Karar: çıktıda orijinaldeki gibi boş kalır, uygulamada rozetsiz görünür.
- **51-00 / 4 “Treat corrosion”** Arıza giderme altında, **56-00 / 8 “Inspect door window”** Söküm/Takım altında işaretli; ikisi de beklenenden farklı.
- Yazım hataları var: “Standart Practices”, “anlysis”, “clerance”, “assemly”, “pasword”, “diffirential”, “Functionaly”, “Inpect”, “tickness”, “buble”, “Restowe”. Çıktı orijinalle karşılaştırılacağı için aynen korunuyor.

## 3. Mevcut listeyle farklar

Uygulamadaki B1 listesi OJT formundan alınmıştı: 46 chapter, 441 iş. Orijinal defter **50 chapter, 465 iş**. Fark 24 iş; hepsi ekleme, çıkarılan iş yok.

| Chapter | Şu an | Orijinal | Fark | Eklenen |
| --- | --- | --- | --- | --- |
| 21-00 Air Conditioning | 18 | 19 | +1 | 4 – Check/replenish air cycle unit oil |
| 24-00 Electrical Power | 21 | 22 | +1 | 1 – Assist in: Charge lead/acid battery (emerg) |
| 28-00 Fuel | 20 | 21 | +1 | 4 – De-activate/ re-activate fuel tank |
| 32-00 Landing Gear | 26 | 27 | +1 | 12 – Test/replace shimmy damper |
| 36-00 Pneumatic systems | 13 | 14 | +1 | 2 – Replace precooler valve |
| 47-00 Inert Gas System | yok | 4 | +4 | Yeni chapter |
| 82-00 Engine water injection | yok | 2 | +2 | Yeni chapter |
| 84-00 Propulsion Augmentation | yok | 1 | +1 | Yeni chapter |
| 61-00 Propeller | yok | 12 | +12 | Yeni chapter, listenin sonunda |
| Diğer 41 chapter | 359 | 359 | 0 | İş sayısı aynı |
| **Toplam** | **441** | **465** | **+24** |  |

**Dikkat: numaralar kayıyor.** Beş chapter'da araya iş girdiği için sonraki işlerin numarası bir artıyor (örnek: 32-00'da “Rig nose wheel steering” 12'den 13'e geçiyor). Mevcut kayıtlar örnek veri olduğu için taşınmayacak; silinip yeni listeyle sıfırdan başlanacak (Bölüm 4.4).

**Liste yamalanmayacak, baştan yüklenecek.** İş sayısı aynı kalan chapter'larda da küçük yazım farkları olabilir. Yeni katalog doğrudan orijinal PDF'ten üretildi; mevcut katalog onunla tamamen değiştirilecek.

## 4. Uygulamada değişecekler

Bu güncelleme sadece **B1 Logbook** modülünü etkiler. İş ekleme akışı, aktif/pasif kuralı ve ekran düzeni aynı kalır; değişen katalog, iki kayıt alanı ve çıktıdır.

### 4.1 Katalog

- Mevcut B1 kataloğu `catalog_b1_v2.json` ile değiştirilir: 50 chapter, 465 iş. Dosya bu raporla birlikte teslim edildi.
- Her işte yeni alanlar: `type` (işlem türü), `pdf_page` ve `pdf_y_center` (orijinal PDF'teki yeri), `xlsx_row` (Excel şablonundaki satırı).
- Her işin kalıcı bir kimliği var (`B11-32-13` gibi). Kayıtlar bu kimliğe bağlanır; ileride liste yine değişirse taşıma kolay olur.
- Chapter sırası `order` alanından gelir, numaradan değil: 61-00 Propeller en sonda görünür.
- 71-00 ve sonrası chapter'lar “Turbine Engines” bölüm başlığı altında gösterilir.
- Ana sayfadaki Logbook kutusunun notu “B1.1 lisansı için” olarak doğru; durum satırı `x / 465 iş` olur.

### 4.2 Kayıt formu

| Alan | Şu an | Yeni durum |
| --- | --- | --- |
| Tarih | Var | Değişmez |
| Yer (Location) | Var | Değişmez |
| Hava aracı / komponent tipi | Var | Değişmez; sütun dar (36 pt), uzun değerler küçültülür |
| Kuyruk / komponent seri no | Var | Değişmez; sütun çok dar (29 pt) |
| **Bakımın tipi** | Yok | **Eklenir.** Sabit liste: Line, Base, A Check, C Check; serbest metin yok (11 Kasım kararı) |
| **Zaman (saat)** | Yok | **Eklenir.** Adam/saat, 0,5 adımlarla (7 Kasım kararı) |
| Bakım kayıt referansı | Var, isteğe bağlı | Değişmez |
| Onaylayıcı | Var | Değişmez |
| İşlem türü | Yok | Kullanıcı girmez; katalogdan gelir, iş şeridinde rozet olarak görünür |
| Trainee adı | Çıktıya yazılıyor | Çıktıdan kalkar; orijinalde sütunu yok |

- Yeni kayıtlarda Bakımın tipi ve Zaman **zorunlu**; ikisi de son girilen değerle önceden dolu gelir.
- Eski kayıtlar silindiği için (Bölüm 4.4) bu iki alanı boş olan kayıt kalmaz; “Eksik” rozetine Logbook'ta gerek yok.
- “Aynı detaylarla başka iş ekle” Bakımın tipini korur, Zamanı temizler.

### 4.3 İlerleme ve filtreler

- Genel yüzde = aktif kaydı olan iş / 465. Chapter listesi 50 satır.
- **Yeni: işlem türüne göre filtre.** İş listesinde ve İlerleme ekranında “Söküm/Takım”, “Test/Ayar” gibi çiplerle süzülebilir. Teknisyen “bugün hangi kontrol işlerim eksik?” sorusunu tek dokunuşla yanıtlar. Veri katalogda hazır olduğu için maliyeti düşük.

### 4.4 Mevcut kayıtlar

**Karar (11.11.2026):** Uygulamadaki B1 kayıtları ve ek işler örnek veri; taşınmayacak, silinecek.

- Yeni katalog yüklenirken B1 defterine ait kayıtlar, ek işler ve bunlara bağlı fotoğraflar silinir.
- Silme tek seferlik bir veritabanı geçişiyle yapılır: şema sürümü artar, B1 kayıt tabloları boşaltılır, katalog sürümü 2 olarak işaretlenir.
- Onaylayıcı listesi ve son kullanılan değerler (tescil, tip, yer) de örnek veriyse Ayarlar → Kayıtlı listeler'den elle temizlenir.
- Eşleme tablosu, eşleşmeyen kayıtlar listesi ve yedekten dönme adımları gerekmiyor.
- Uygulama başkalarına dağıtıldıktan sonra katalog yine değişirse taşıma gerekecek. Her işin kalıcı kimliği (`B11-32-13` gibi) bunun için şimdiden katalogda.

✅ *Başarı kriteri:* Güncellemeden sonra B1 defterinde 0 kayıt ve 0 ek iş var; 50 chapter ve 465 iş görünüyor; ilerleme %0 / 465; ilk yeni kayıt doğru işe bağlanıyor.

### 4.5 Kapak ve ek işler

- **Kapak:** Orijinalde kapak ve kişisel bilgi alanı yok. B1 çıktısından kapak sayfası kalkar; teknisyenin adı sadece dosya adında yer alır. Ayarlar'daki trainee ve eğitim bilgileri silinmez, OJT Logbook için saklanır.
- **Ek işler (karar: kalıyor):** “Listede olmayan iş ekle” B1 Logbook'ta aynen çalışmaya devam eder. Ek iş formuna da Bakımın tipi ve Zaman alanları eklenir; işlem türü isteğe bağlı olarak altı türden seçilebilir. Orijinal defterde ek iş bölümü olmadığı için ek işler 27 sayfalık asıl tabloya karıştırılmaz; çıktının sonuna aynı sütun düzeninde ayrı “Ek İşler” sayfaları olarak eklenir (Bölüm 5.3). Ek işler yüzdeye girmez.

### 4.6 Güncelleme 1 ile ilişki

- Logbook → Experience eşlemesinde iki yeni alan da taşınır: Zaman → Experience'taki süre alanı; Bakımın tipi → Experience item'ına aynı adla eklenir.
- B2 için aynı yöntem hazır: B2 defterinin orijinal PDF'i gelirse katalog ve şablon aynı araçlarla çıkarılır.

## 5. Export çözümü

**Öneri:** Tam defter için iki biçim birlikte verilsin. **PDF**, orijinal dosyanın kendisinin üzerine yazılarak üretilir ve birebir aynıdır. **Excel**, orijinalden yeniden kurduğum şablonla üretilir ve düzenlenebilir kopya olur. İkisini de denedim; sonuçlar aşağıda.

### 5.1 Yol A — Orijinal PDF'in üzerine yazmak (birebir)

Orijinal 27 sayfalık PDF uygulamaya gömülür. Her işin hangi sayfada ve hangi yükseklikte olduğu katalogda kayıtlıdır; sütunların yatay konumu sabittir. Uygulama aktif kayıtların değerlerini bu koordinatlara metin olarak basar. Tablo, çizgiler ve iş metinleri orijinal dosyadan geldiği için biçim farkı oluşmaz.

**Deneme sonucu:** 76 örnek kaydı (uydurma verilerle) orijinal PDF'e bastım. 27 sayfanın hepsinde değerler doğru satırın doğru hücresine oturdu. Örnek dosya: `B1.1_ornek_dolu_defter_DENEME.pdf`.

| Sütun | PDF'te yatay aralık (pt) | Genişlik |
| --- | --- | --- |
| Tarih | 392,6 – 437,8 | 45 |
| Yer | 437,8 – 484,9 | 47 |
| Hava aracı / komp. tipi | 484,9 – 520,8 | 36 |
| Kuyruk / seri no | 520,8 – 549,5 | 29 |
| Bakımın tipi | 549,5 – 585,4 | 36 |
| Zaman (saat) | 585,4 – 623,1 | 38 |
| Bakım kayıt referansı | 623,1 – 697,9 | 75 |
| Onaylayıcı | 697,9 – 772,5 | 75 |

Sayfa 841,9 × 595,3 pt; iş satırı yüksekliği 21,25 pt.

**Yazım kuralları:**

- Yazı tipi 7 pt. Değer hücreye sığmıyorsa 4,5 pt'ye kadar küçültülür; yine sığmazsa referans iki satıra bölünür, diğerleri “…” ile kesilir ve uygulama çıktıdan önce uyarır.
- Tarih `GG/AA/YY`, süre virgüllü (`1,5`), tescil büyük harf.
- **Onaylayıcı adı hücrenin üst kenarına, küçük puntoyla (6 pt) yazılır**; altında mühür ve imza için yer kalır. Bu kural kesinleşti; deneme dosyasında ad ortalanmış duruyor, uygulamada üste yazılacak.
- Türkçe karakterler için yazı tipi PDF'e gömülür.

**Flutter tarafı (doğrulanmalı):** Var olan bir PDF'i açıp üzerine çizmek için bilinen paket `syncfusion_flutter_pdf`. Lisansı ücretsiz “community” koşullarına bağlı; yayından önce koşulları okumalısın. Yaygın `pdf` paketi var olan PDF sayfalarını içe alamıyor. Syncfusion uygun çıkmazsa yedek yol: 27 sayfa uygulamaya arka plan görseli olarak konur ve `pdf` paketiyle üzerine yazılır; sonuç aynı görünür ama dosya büyür ve arka plan metni seçilemez olur.

### 5.2 Yol B — Yeniden kurulan Excel şablonu

Orijinalin Excel'i bulunamadığı için şablonu PDF'teki ölçülerden yeniden kurdum: `B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri_sablon.xlsx`.

**Doğrulanan:**

- 465 işin numarası, açıklaması ve işlem türü işareti katalogla birebir (otomatik karşılaştırma, 0 fark).
- LibreOffice ile PDF'e çevrildiğinde **27 sayfa** çıkıyor; sayfa sonları orijinalle aynı işlerde ve her sayfadaki “x” sayısı orijinalle eşit.
- Başlık her sayfada tekrar ediyor, alt bilgi “Sayfa X / 27”; gri chapter bantları ve sarı “Turbine Engines” bandı yerinde.

**Doğrulanmayan:** Microsoft Excel'de açıp yazdırma önizlemesine bakamadım. Satır yükseklikleri ve yazı tipi Excel'de birkaç punto farklı görünebilir; bunu senin kontrol etmen gerekiyor.

**Hücre eşlemesi:** A İşlem Sayısı · B Chapter No · C Yapılan İşlem · D–I işlem türleri · **J** Tarih · **K** Yer · **L** Tip · **M** Kuyruk/Seri No · **N** Bakımın Tipi · **O** Zaman · **P** Referans · **Q** Onaylayıcı. Her işin satırı katalogdaki `xlsx_row` alanında.

Q sütununda (Onaylayıcı) hücre hizalaması üst-sol ve yazı 6 pt; PDF'teki gibi mühür ve imza için yer kalır.

Uygulamadaki mevcut Excel motoru zaten bir şablonun hücrelerini dolduruyor. Burada değişen şablon dosyası ve sütun eşlemesi; motorun mantığı aynı kalır.

### 5.3 İki butonun yeni davranışı

| Buton | Çıktı | Yöntem |
| --- | --- | --- |
| **Deftere Dönüştür** | PDF (varsayılan) veya Excel | PDF: Yol A. Excel: Yol B, şablonun `xlsx_row` satırlarına yazılır |
| **Yapılan İşleri İndir** | Excel | Şablonun başlığı + sadece aktif kaydı olan işler, kendi chapter bantlarının altında; iş numaraları değişmez (mevcut “Yol B” mantığı, yeni sütunlarla) |

- **PDF varsayılan (karar).** Defter basılıp imzalatılıyor, sonra taranıp PDF olarak gönderiliyor. Bu akışta basılan dosyanın orijinalle birebir olması önemli; bu yüzden “Deftere Dönüştür” doğrudan PDF üretir. Excel, aynı ekranda ikinci seçenek olarak durur.
- **Baskı notu:** PDF “gerçek boyut” (%100) ayarıyla A4 yatay basılmalı. Uygulama paylaşım ekranında bunu bir satırla hatırlatır.
- **Ek işler:** Asıl 27 sayfa değişmez. Ek iş varsa çıktının sonuna “Ek İşler” sayfaları eklenir: orijinalle aynı başlık, sütunlar ve satır ölçüleri, sayfa başına 18 satır. “Yapılan İşlem” sütununa kullanıcının yazdığı iş açıklaması, Chapter No sütununa girdiği chapter gelir; işlem türü seçildiyse ilgili kutuya “x” konur. PDF'te bu sayfalar aynı ölçülerle baştan çizilir; Excel'de ayrı bir “Ek İşler” sayfası olur. Kullanıcı çıktı alırken “Ek işleri dahil et” seçeneğini kapatabilir.
- **Ek sayfalarda sayfa numarası:** Orijinal 27 sayfanın altında “Sayfa X / 27” basılı. Ek iş varsa PDF'te bu yazı beyaz bir kutuyla örtülüp yeni toplamla yeniden yazılır ve ek sayfalar numarayı sürdürür (“Sayfa 28 / 29”). Ek iş yoksa orijinal alt bilgiye dokunulmaz.
- “Yapılan işler”in PDF'i ilk aşamada yok: satırlar yeniden dizildiği için orijinalin üzerine yazılamıyor. Ek iş sayfaları için yazılacak tablo çizici aynı işi göreceğinden, o hazır olunca bu PDF de az emekle eklenebilir.
- Dosya adları: `STAMP_B1.1_Logbook_AdSoyad_11112026.pdf` / `.xlsx`, `STAMP_B1.1_Yapilanlar_AdSoyad_11112026.xlsx`.
- Pasif kayıtlar hiçbir çıktıya girmez.

✅ *Başarı kriteri:* PDF çıktısı orijinalle aynı sayfa sayısında ve boş hücreleri orijinalle aynı; 465 işin hepsine kayıt girilmiş bir test defterinde hiçbir değer hücre dışına taşmıyor ve yanlış satıra düşmüyor; Excel çıktısı Microsoft Excel'de 27 sayfa yazdırılıyor; aynı kayıtlarla üretilen PDF ve Excel'deki değerler birbirinin aynısı.

## 6. Yol haritası

Bu güncelleme, Güncelleme 1'den bağımsız yapılabilir. Önerim önce bunu bitirmek: Logbook'un içeriği yanlış listeye dayanırken üzerine Experience eşlemesi kurmak, aynı taşımayı iki kez yaptırır.

**Faz K1 — Katalog ve taşıma**

1. `catalog_b1_v2.json`'u uygulamaya koy; chapter sırası, “Turbine Engines” başlığı ve işlem türü rozetini göster.
2. Mevcut B1 kayıtlarını, ek işleri ve fotoğraflarını silen tek seferlik veritabanı geçişini yaz (örnek veri).
3. Yeni katalogla birkaç kayıt girip defteri, ilerlemeyi ve yüzdeyi dene.

✅ *Başarı kriteri:* Uygulamada 50 chapter ve 465 iş görünüyor; Bölüm 4.4'teki kriterler sağlanıyor.

**Faz K2 — Kayıt formu**

1. Bakımın tipi ve Zaman alanlarını ekle; son değeri hatırla.
2. Ek iş formuna aynı iki alan ve isteğe bağlı işlem türü seçimi.
3. İşlem türüne göre filtre çipleri.

✅ *Başarı kriteri:* Yeni kayıt iki alan dolmadan kaydedilmiyor; filtre sayıları Bölüm 2'deki dağılımla aynı (144 / 97 / 88 / 86 / 26 / 23).

**Faz K3 — Excel çıktısı**

1. Şablonu Microsoft Excel'de açıp yazdırma önizlemesini kontrol et; gerekirse satır yüksekliklerini düzelt.
2. Motoru yeni şablona ve J–Q sütunlarına bağla.
3. “Yapılan İşleri İndir”i yeni sütunlarla güncelle; kapak sayfasını kaldır.

✅ *Başarı kriteri:* Excel'de 27 sayfa; 465 kayıtlı test defterinde her değer doğru satır ve sütunda; “Yapılanlar” sadece aktif kayıtlı işleri içeriyor.

**Faz K4 — PDF çıktısı**

1. Paket kararı: Syncfusion lisans koşullarını kontrol et; uygun değilse arka plan görseli yoluna geç.
2. Orijinal PDF'i göm, koordinatlara yazan modülü kur; yazı tipini göm.
3. Küçültme, iki satıra bölme ve kesme kuralları; PDF / Excel seçimi; “Ek İşler” sayfalarını çizen tablo modülü.

✅ *Başarı kriteri:* Bölüm 5'teki kriterler; orta seviye bir Android telefonda 465 kayıtlı PDF 5 saniyenin altında üretiliyor; Türkçe karakterler doğru basılıyor.

**Faz K5 — Doğrulama**

1. Bir teknisyenin gerçek kayıtlarıyla PDF üret, yazdır, orijinal boş defterin baskısıyla üst üste koy.
2. Çıktıyı defteri teslim alacak kişiye ya da birime göster.

✅ *Başarı kriteri:* Baskıda çizgiler ve metinler üst üste geliyor; teslim alan taraf çıktıyı kabul ediyor.

## 7. Açık sorular ve sonraki adımlar

### Kararlar (11.11.2026)

1. **Teslim biçimi:** Defter basılıp imzalatılıyor, taranıp PDF olarak gönderiliyor. PDF varsayılan çıktı, Excel ikinci seçenek.
2. **Ek işler:** “Listede olmayan iş ekle” kalıyor. Ek iş sayfaları orijinal defterle aynı formatta olur; farkı, “Yapılan İşlem” sütununu defteri dolduran kişinin yazmasıdır. Bu haliyle kabul ediliyor.
3. **Kullanıcılar:** Uygulama sadece sende yüklü ve içindeki B1 kayıtları örnek veri; taşınmayacak, silinip yeni listeyle sıfırdan başlanacak.
4. **Onaylayıcı adı:** Mühür ve imzaya yer kalacak şekilde, kutunun üst kenarına küçük puntoyla yazılır.
5. **Bakımın tipi listesi:** Şimdilik Line, Base, A Check, C Check; serbest metin yok.
6. **25-00 / 15:** Orijinaldeki gibi işlem türü işaretsiz kalır; uygulamada rozetsiz görünür.

### Senden beklenen kontrol

1. Excel şablonunu Microsoft Excel'de açıp yazdırma önizlemesinde 27 sayfa çıktığını ve orijinale benzediğini kontrol et.
2. Deneme PDF'ini açıp değerlerin hücrelere oturuşuna bak; yazı boyutu ve hizalama için görüşünü söyle.
3. B2 defterinin orijinal PDF'i varsa gönder; aynı yöntemle kataloğu ve şablonu çıkarayım.

### Hemen sonraki adımlar

1. Faz K1: kataloğu değiştir, eşleme tablosunu üret.
2. Paralelde Syncfusion lisans koşullarını oku ve PDF paketine karar ver.

## 8. Tam iş listesi: B1.1 Temel Bakım Deneyimi Kayıt Defteri

50 chapter, 465 iş. Sıra, numaralar, yazım ve işlem türleri orijinal PDF'teki gibidir.

### 05-00 Time limits/Maintenance checks (9 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Perform preflight/daily check | Yer işlemleri |
| 2 | Check aircraft against equipment list | Yer işlemleri |
| 3 | Apply/assist zonal inspection programme in “B” or “C” check (transport category aircraft) | Kontrol |
| 4 | Assist carrying out a non-scheduled maintenance check i.a.w. AMM | Kontrol |
| 5 | Assist to fill out aircraft maintenance log book for hold item | Yer işlemleri |
| 6 | Apply any airworthiness directive | Kontrol |
| 7 | Review records for compliance with component life limits | Kontrol |
| 8 | Apply/assist an inspection procedure following such as hard/side load landing, bird/ hail strike etc. | Kontrol |
| 9 | Apply/assist an inspection procedure following lightning strike | Kontrol |

### 06-00 Dimensions/Areas (2 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Locate component(s) by zone/station number | Yer işlemleri |
| 2 | Perform symmetry check | Kontrol |

### 07-00 Lifting and Shoring (3 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Assist in: Jack aircraft main or nose wheel | Yer işlemleri |
| 2 | Assist in: Jack complete aircraft | Yer işlemleri |
| 3 | Assist in: Sling or trestle major component | Yer işlemleri |

### 08-00 Levelling/Weighing (3 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Manage leveling of aircraft | Yer işlemleri |
| 2 | Assist in weighing of aircraft | Yer işlemleri |
| 3 | Prepare aircraft for weighing | Yer işlemleri |

### 09-00 Towing and Taxiing (3 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Prepare for aircraft towing | Yer işlemleri |
| 2 | Be part of aircraft towing team (on ground) | Yer işlemleri |
| 3 | Be part of aircraft towing team (in cockpit) | Yer işlemleri |

### 10-00 Parking and Mooring (3 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Park, secure and cover aircraft | Yer işlemleri |
| 2 | Secure engine rotor blades | Yer işlemleri |
| 3 | Assist in position aircraft in maintenance dock | Yer işlemleri |

### 11-00 Placards and Markings (2 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Check aircraft for correct placards | Kontrol |
| 2 | Check aircraft for correct markings | Kontrol |

### 12-00 Servicing (12 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Refuel aircraft (pressure) | Yer işlemleri |
| 2 | Defuel aircraft (pressure) | Yer işlemleri |
| 3 | Check/adjust tire pressures | Yer işlemleri |
| 4 | Check/replenish engine oil level | Yer işlemleri |
| 5 | Check/replenish IDG/CSD oil level | Yer işlemleri |
| 6 | Check/replenish hydraulic fluid level | Yer işlemleri |
| 7 | Lubricate flight controls (flap, slat, elevator, rudder or aileron) | Yer işlemleri |
| 8 | Lubricate landing gear & doors | Yer işlemleri |
| 9 | Check/replenish accumulator pressure | Yer işlemleri |
| 10 | Connect electrical ground power | Yer işlemleri |
| 11 | Establish air starter | Yer işlemleri |
| 12 | Service toilet/potable water system | Yer işlemleri |

### 20-00 Standart Practices (9 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Check bonding | Kontrol |
| 2 | Change bonding strips | Tamir/MEL |
| 3 | Repair faulty wiring | Tamir/MEL |
| 4 | Repair connector | Tamir/MEL |
| 5 | Perform grounding aircraft | Yer işlemleri |
| 6 | Prepare and apply sealant | Yer işlemleri |
| 7 | Repair hose/pipe | Tamir/MEL |
| 8 | Implement ESDS procedures | Yer işlemleri |
| 9 | Wear-out screw | Tamir/MEL |

### 21-00 Air Conditioning (19 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Check operation of air conditioning system | Test/Ayar |
| 2 | Replace flow control valve | Söküm/Takım |
| 3 | Replace air cooling system component (reheater, extractor, condenser etc) | Söküm/Takım |
| 4 | Check/replenish air cycle unit oil | Yer işlemleri |
| 5 | Replace heat exchanger | Söküm/Takım |
| 6 | Replace cabin blower/recirculation fan | Söküm/Takım |
| 7 | Replace recirculation filter | Söküm/Takım |
| 8 | Functionally test pack temperature control | Test/Ayar |
| 9 | Functionally test trim/hot air valves | Test/Ayar |
| 10 | De-activate/re-activate pack temperature control | Tamir/MEL |
| 11 | Replace zone temperature sensor | Söküm/Takım |
| 12 | Check operation of pressurisation system | Test/Ayar |
| 13 | Replace pressurisation controller | Söküm/Takım |
| 14 | Clean outflow valve | Yer işlemleri |
| 15 | Functionally test outflow valve operation | Test/Ayar |
| 16 | Replace safety valve | Söküm/Takım |
| 17 | De-activate/re-activate cargo isolation valve | Tamir/MEL |
| 18 | De-activate/re-activate avionics ventilation components | Tamir/MEL |
| 19 | Troubleshoot faulty system | Arıza giderme |

### 22-00 Auto flight (5 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Check flight management systems | Kontrol |
| 2 | Install hydraulical servos | Söküm/Takım |
| 3 | Rig bridle cables | Test/Ayar |
| 4 | Replace control panel | Söküm/Takım |
| 5 | Replacement of the auto flight system LRUs in case of fly-by-wire aircraft | Söküm/Takım |

### 23-00 Communications (9 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace HF/VHF com unit | Söküm/Takım |
| 2 | Replace static discharge wicks | Söküm/Takım |
| 3 | Check operation of radios | Kontrol |
| 4 | Perform operational check of passenger address system | Test/Ayar |
| 5 | Functionally check audio integrating system | Test/Ayar |
| 6 | Check flight/service interphone system | Kontrol |
| 7 | Check flight/ground crew call system | Kontrol |
| 8 | Check ELT for compliance with regulations | Kontrol |
| 9 | Troubleshoot faulty system | Arıza giderme |

### 24-00 Electrical Power (22 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Assist in: Charge lead/acid battery (emerg) | Yer işlemleri |
| 2 | Assist in: Charge Ni-Cad battery | Yer işlemleri |
| 3 | Change emergency battery/ power supply | Söküm/Takım |
| 4 | Replace integrated drive generator/constant speed drive/generator | Söküm/Takım |
| 5 | Replace IDG/ CSD oil cooler | Söküm/Takım |
| 6 | Replace IDG/ CSD filter | Söküm/Takım |
| 7 | Check AC/DC voltage indication | Kontrol |
| 8 | Replace relay | Söküm/Takım |
| 9 | Replace switch | Söküm/Takım |
| 10 | Replace circuit breaker | Söküm/Takım |
| 11 | Adjust voltage regulator | Test/Ayar |
| 12 | Change voltage regulator | Söküm/Takım |
| 13 | Amend electrical load anlysis report | Kontrol |
| 14 | Repair/replace electrical feeder cable | Tamir/MEL |
| 15 | Replace T/R unit | Söküm/Takım |
| 16 | Replace engine generator control unit | Söküm/Takım |
| 17 | Replace inverter | Söküm/Takım |
| 18 | Perform functional check of integrated drive generator/constant speed drive/generator | Test/Ayar |
| 19 | Perform functional check of voltage regulator | Test/Ayar |
| 20 | Perform functional check of emergency generation system | Test/Ayar |
| 21 | Perform using standby power | Test/Ayar |
| 22 | Troubleshoot faulty system | Arıza giderme |

### 25-00 Equipment/Furnishings (22 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace crew seats | Söküm/Takım |
| 2 | Check inertia reels of crew seats | Kontrol |
| 3 | Replace passenger seats | Söküm/Takım |
| 4 | Check passenger seats/belts for security | Kontrol |
| 5 | Repair seat upholstery | Tamir/MEL |
| 6 | Change cabin configuration | Söküm/Takım |
| 7 | Remove and install ceiling and sidewall panels | Söküm/Takım |
| 8 | Remove and install passenger compartment floor panel | Söküm/Takım |
| 9 | Remove and install light covers | Söküm/Takım |
| 10 | Remove and install passenger service unit | Söküm/Takım |
| 11 | Remove/install galley | Söküm/Takım |
| 12 | Remove/install lavatory | Söküm/Takım |
| 13 | Inspect lavatory waste bin flap closure | Kontrol |
| 14 | Repair toilet waste container | Tamir/MEL |
| 15 | Check cargo compartment integrity | (işaretsiz) |
| 16 | Check/install cargo blowout panel | Kontrol |
| 17 | Replace cargo loading system equipment | Söküm/Takım |
| 18 | Test cargo loading system | Test/Ayar |
| 19 | Check emergency equipment | Kontrol |
| 20 | Check escape slide pressure | Kontrol |
| 21 | Replace escape slides | Söküm/Takım |
| 22 | Replace escape ropes | Söküm/Takım |

### 26-00 Fire protection (8 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Check engine fire bottle contents | Kontrol |
| 2 | Check/test operation of fire/smoke detection and warning system | Test/Ayar |
| 3 | Check cabin fire extinguisher contents | Kontrol |
| 4 | Check lavatory smoke detector system | Test/Ayar |
| 5 | Install new fire bottle | Söküm/Takım |
| 6 | Replace fire bottle squib | Söküm/Takım |
| 7 | Inspect engine fire wire detection systems | Test/Ayar |
| 8 | Troubleshoot faulty system | Arıza giderme |

### 27-00 Flight Controls (19 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Perform flaps & slats operation | Yer işlemleri |
| 2 | Perform THS operation manually | Yer işlemleri |
| 3 | Functionally test the primary flight controls | Test/Ayar |
| 4 | Functionally test the flap system | Test/Ayar |
| 5 | Functionally test the side stick/control column assembly | Test/Ayar |
| 6 | Functionally test of the THS | Test/Ayar |
| 7 | Inspect primary flight controls and related components i.a.w. AMM | Kontrol |
| 8 | Replace aileron/ elevator/rudder | Söküm/Takım |
| 9 | Replace horizontal/ vertical stabilizer | Söküm/Takım |
| 10 | Replace slats/ flaps | Söküm/Takım |
| 11 | Replace hydraulically powered flight control unit | Söküm/Takım |
| 12 | Replace spoiler/ air brake | Söküm/Takım |
| 13 | Replace tab | Söküm/Takım |
| 14 | Adjust tab | Test/Ayar |
| 15 | Rig primary flight controls | Test/Ayar |
| 16 | Adjust control cable tension | Test/Ayar |
| 17 | Install control cable and fittings | Tamir/MEL |
| 18 | De-activate/re-activate the aileron/elevator/rudder servo control | Tamir/MEL |
| 19 | Troubleshoot faulty system | Arıza giderme |

### 28-00 Fuel (21 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Remove/ install fuel pipes | Söküm/Takım |
| 2 | Perform fuel leak test from the tank | Kontrol |
| 3 | Inspect the tank venting system | Kontrol |
| 4 | De-activate/ re-activate fuel tank | Tamir/MEL |
| 5 | Functionally check the engine fuel pump system | Test/Ayar |
| 6 | Carry out tank to tank fuel transfer | Yer işlemleri |
| 7 | Functionally check crossfeed system | Test/Ayar |
| 8 | Functionally test the APU fuel pump system | Test/Ayar |
| 9 | Drain water from the tank | Yer işlemleri |
| 10 | Replace booster pump | Söküm/Takım |
| 11 | Replace refuel/defuel valve | Söküm/Takım |
| 12 | Replace magnetic fuel level indicators | Söküm/Takım |
| 13 | Replace water drain valve | Söküm/Takım |
| 14 | De-activate/re-activate the fuel valve ( refuel/ defuel, X-feed) | Tamir/MEL |
| 15 | Check/calculate fuel contents manually | Yer işlemleri |
| 16 | Check calibration of fuel quantity gauges | Kontrol |
| 17 | Functionally check operation of the refuel/ defuel valves | Test/Ayar |
| 18 | Functionally check operation of fuel dump/jettison system | Test/Ayar |
| 19 | Defuel manually | Yer işlemleri |
| 20 | Refuel manually | Yer işlemleri |
| 21 | Troubleshoot faulty system | Arıza giderme |

### 29-00 Hydraulics (21 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Pressurize/depressurize the hydraulic reservoir | Yer işlemleri |
| 2 | Perform pressurisation/depressurisation of the hydraulic system normal and auxiliary | Yer işlemleri |
| 3 | Remove/fix hydraulic line | Söküm/Takım |
| 4 | Check indicating systems | Kontrol |
| 5 | Check filter clog indicators | Kontrol |
| 6 | Remove and check case drain filter | Söküm/Takım |
| 7 | Replace filter | Söküm/Takım |
| 8 | Replace engine-driven pump | Söküm/Takım |
| 9 | Replace auxiliary pump (electrical, hydraulical or air operated) | Söküm/Takım |
| 10 | Inspect accumulator internal leakage | Kontrol |
| 11 | Replace check valve/ restrictor | Söküm/Takım |
| 12 | Functionally check operation of fire shut off valve | Test/Ayar |
| 13 | Perform operational check of emergency power source | Test/Ayar |
| 14 | Perform sampling of hydraulic system fluid | Yer işlemleri |
| 15 | Perform bleeding by system operating | Yer işlemleri |
| 16 | Perform flushing of the reservoir/system | Yer işlemleri |
| 17 | Perform pressurization of the system with hydraulic ground cart | Yer işlemleri |
| 18 | Inspect external leakage | Kontrol |
| 19 | Inspect internal leakage | Kontrol |
| 20 | Be part of internal hydraulic leakage test team | Kontrol |
| 21 | Troubleshoot faulty system | Arıza giderme |

### 30-00 Ice and rain protection (9 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace anti-ice/de-ice valve | Söküm/Takım |
| 2 | Replace wiper motor | Söküm/Takım |
| 3 | Functionally test of the pitot-probe ice protection system | Test/Ayar |
| 4 | Functionally test of the TAT ice protection system | Test/Ayar |
| 5 | Functionally test of the wing ice protection system | Test/Ayar |
| 6 | Assistance to the operational test of the engine air-intake ice protection (with engines operating) | Kontrol |
| 7 | Check drain mast heating system | Kontrol |
| 8 | Functionally test of cockpit windows heating system | Test/Ayar |
| 9 | Troubleshoot faulty system | Arıza giderme |

### 31-00 Indicating/recording systems (13 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace flight data recorder | Söküm/Takım |
| 2 | Replace clock | Söküm/Takım |
| 3 | Adjust clock | Test/Ayar |
| 4 | Perform FDR/DFDR data retrieval | Yer işlemleri |
| 5 | Functionally check underwater locator beacon | Test/Ayar |
| 6 | Functionally check take off/ landing warning system | Test/Ayar |
| 7 | Functionally check aural warning system | Test/Ayar |
| 8 | Inspect for HIRF requirements | Kontrol |
| 9 | Start/stop EIS procedure | Yer işlemleri |
| 10 | Bite test of the CFDIU/CMS | Test/Ayar |
| 11 | Bite test of the ECAM/EICAS | Test/Ayar |
| 12 | Ground scanning of the central warning system | Test/Ayar |
| 13 | Troubleshoot faulty system | Arıza giderme |

### 32-00 Landing Gear (27 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Perform operational test of the landing gear & doors | Test/Ayar |
| 2 | Perform gear retraction/simulation. | Test/Ayar |
| 3 | Functionally check/test landing gear emergency extension | Test/Ayar |
| 4 | Replace gear retraction actuator | Söküm/Takım |
| 5 | Replace uplock/downlock assembly | Söküm/Takım |
| 6 | Change bungees. | Söküm/Takım |
| 7 | Adjust micro switch | Test/Ayar |
| 8 | Adjust proximity sensor | Test/Ayar |
| 9 | Replace shock strut seals | Yer işlemleri |
| 10 | Perform servicing to the shock strut | Yer işlemleri |
| 11 | Check/service truck tilt actuator/pitch damper | Yer işlemleri |
| 12 | Test/replace shimmy damper | Test/Ayar |
| 13 | Rig nose wheel steering | Kontrol |
| 14 | Functionally test of the nose wheel steering system | Test/Ayar |
| 15 | Replace main/nose wheel | Söküm/Takım |
| 16 | Replace brake unit | Söküm/Takım |
| 17 | De-activate brake unit | Tamir/MEL |
| 18 | Replace brake control/metering valve | Yer işlemleri |
| 19 | Bleed brakes | Yer işlemleri |
| 20 | Reset fuse | Yer işlemleri |
| 21 | Replace brake fan | Söküm/Takım |
| 22 | Test anti skid unit | Test/Ayar |
| 23 | Test auto-brake system | Test/Ayar |
| 24 | Replace anti-skid valve | Söküm/Takım |
| 25 | Change the air-ground sensing system configuration ground to air | Test/Ayar |
| 26 | Check/ replace tail skid cartridge | Yer işlemleri |
| 27 | Troubleshoot faulty system | Arıza giderme |

### 33-00 Lights (9 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace rotating beacon | Söküm/Takım |
| 2 | Replace landing lights | Söküm/Takım |
| 3 | Replace navigation lights | Söküm/Takım |
| 4 | Replace cabin interior lights | Söküm/Takım |
| 5 | Replace wing/engine scan lights (ice inspection lights) | Söküm/Takım |
| 6 | Replace logo lights | Söküm/Takım |
| 7 | Replace emergency lighting system battery | Söküm/Takım |
| 8 | Perform emergency lighting system checks | Kontrol |
| 9 | Troubleshoot faulty system | Arıza giderme |

### 34-00 Navigation (9 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Check navigation instruments in the flight compartment | Kontrol |
| 2 | Replace airspeed indicator | Söküm/Takım |
| 3 | Replace electrical (barometric) altimeter | Söküm/Takım |
| 4 | Replace radio altimeter | Söküm/Takım |
| 5 | Replace the standby altitude reference system indicator | Söküm/Takım |
| 6 | Replace VOR unit | Söküm/Takım |
| 7 | Replace IRU/ADIRU | Söküm/Takım |
| 8 | Align IRS System | Test/Ayar |
| 9 | Update flight management system database | Yer işlemleri |

### 35-00 Oxygen (12 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Inspect on-board oxygen equipment | Kontrol |
| 2 | Replace crew oxygen cylinder | Söküm/Takım |
| 3 | Replace regulator | Söküm/Takım |
| 4 | Inspect/install green disk | Kontrol |
| 5 | Perform leak test for oxygen lines | Kontrol |
| 6 | Functionally test crew oxygen system | Test/Ayar |
| 7 | Assess oxygen cylinder low pressure for flight | Tamir/MEL |
| 8 | Functionally test the crew oxygen mask | Test/Ayar |
| 9 | Perform pax oxygen system deployment check | Test/Ayar |
| 10 | Replace pax oxygen generator | Söküm/Takım |
| 11 | Restowe the pax oxygen system masks | Yer işlemleri |
| 12 | Troubleshoot faulty system | Arıza giderme |

### 36-00 Pneumatic systems (14 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace precooler | Söküm/Takım |
| 2 | Replace precooler valve | Söküm/Takım |
| 3 | Perform operation check of air temperature switch | Test/Ayar |
| 4 | Perform operation check of air temperature sensor | Test/Ayar |
| 5 | Replace air shut off/bleed/pressure regulating valve | Söküm/Takım |
| 6 | De-activate/re-activate bleed/pressure regulating valve | Tamir/MEL |
| 7 | Replace HP and regulator valve | Söküm/Takım |
| 8 | Connect HP ground cart | Yer işlemleri |
| 9 | Check pneumatic system pressure | Kontrol |
| 10 | Functionally test the crossfeed system operation | Test/Ayar |
| 11 | Check/test leak detection system | Kontrol |
| 12 | Replace air filter | Söküm/Takım |
| 13 | Check for leaks | Kontrol |
| 14 | Troubleshoot faulty system | Arıza giderme |

### 38-00 Water/Waste (14 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Pressurize water tank manually | Yer işlemleri |
| 2 | Replace water tank filter | Söküm/Takım |
| 3 | Perform water heater reset/functional check | Yer işlemleri |
| 4 | Disinfect the water tank and distribution system | Yer işlemleri |
| 5 | Drain the water system | Yer işlemleri |
| 6 | Replace tap | Söküm/Takım |
| 7 | Functionally check the door sill drain system | Kontrol |
| 8 | Functionally check the sink drain system | Kontrol |
| 9 | Clean/flush the waste tank | Yer işlemleri |
| 10 | Replace waste drain valve | Söküm/Takım |
| 11 | Replace toilet flush pump | Söküm/Takım |
| 12 | Perform vacuum toilet system lines cleaning | Yer işlemleri |
| 13 | Functionally check the vacuum toilet system operation | Test/Ayar |
| 14 | Troubleshoot faulty system | Arıza giderme |

### 45-00 Central Maintenance System (4 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Retrieve data from central maintenance unit (CMU) | Yer işlemleri |
| 2 | Replace CMU | Söküm/Takım |
| 3 | Print out last leg report | Yer işlemleri |
| 4 | Perform system check other than central maintenance system | Kontrol |

### 47-00 Inert Gas System (4 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Functionaly check nitrogen generation system | Test/Ayar |
| 2 | Inpect leak check of the nitrogen generation system | Kontrol |
| 3 | Replace air separation module | Söküm/Takım |
| 4 | Remove/ install drain cap | Söküm/Takım |

### 49-00 APU (11 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Start and shut-down the APU | Yer işlemleri |
| 2 | Remove/install the APU | Söküm/Takım |
| 3 | Remove/install the inlet guide-vane actuator | Söküm/Takım |
| 4 | Functionally test the APU emergency shut-down | Test/Ayar |
| 5 | Functionally test of the APU operation | Test/Ayar |
| 6 | Replace starter/generator of the APU | Söküm/Takım |
| 7 | Replace speed sensor | Söküm/Takım |
| 8 | Replace APU generator control unit | Söküm/Takım |
| 9 | Functionally check the fuel/oil solenoid | Test/Ayar |
| 10 | Replace filter(s) of APU | Söküm/Takım |
| 11 | Trouble shoot faulty system | Arıza giderme |

### 51-00 Structures (5 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Assess any damage on metallic materials (dent/ gouge/ scratch/ crack) | Kontrol |
| 2 | Asses any damage on composite materials (delamination/ disbonding etc.) | Kontrol |
| 3 | Perform tap test | Kontrol |
| 4 | Treat corrosion | Arıza giderme |
| 5 | Apply protective treatment | Yer işlemleri |

### 52-00 Doors (20 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Inspect passenger cabin door i.a.w. AMM | Kontrol |
| 2 | Rig locking mechanism of passenger cabin door | Test/Ayar |
| 3 | Adjust locking mechanism/ hinges of passenger cabin door | Test/Ayar |
| 4 | Adjust stop fittings of passenger cabin door | Test/Ayar |
| 5 | Remove/install door seal | Söküm/Takım |
| 6 | Lubricate passenger cabin door mechanism | Yer işlemleri |
| 7 | Functionally test the suspension of the passenger cabin door | Kontrol |
| 8 | Functionally check escape slide system | Kontrol |
| 9 | De-activate the passenger cabin door for flight | Tamir/MEL |
| 10 | Check operation of emergency exits | Yer işlemleri |
| 11 | Functionally test the door warning system | Test/Ayar |
| 12 | Inspect cargo door i.a.w. AMM | Kontrol |
| 13 | Sling the cargo door | Yer işlemleri |
| 14 | Lubricate cargo door mechanism | Yer işlemleri |
| 15 | Functionally test the cockpit door electrical locking system | Test/Ayar |
| 16 | Change pasword of the cockpit door electrical locking system | Yer işlemleri |
| 17 | Functionally test the cockpit door diffirential pressure unlocking system | Test/Ayar |
| 18 | Functionally test the air stair | Test/Ayar |
| 19 | Close the air stair manually | Yer işlemleri |
| 20 | Troubleshoot faulty system | Arıza giderme |

### 53-00 Fuselage (4 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Remove/install radome | Söküm/Takım |
| 2 | Inspect/ close radome | Kontrol |
| 3 | Remove/install belly fairings | Söküm/Takım |
| 4 | Check/replace fuselage drain | Kontrol |

### 54-00 Nacelles/ Pylons (4 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Inspect corrosion on pylon | Kontrol |
| 2 | Remove Pylon | Söküm/Takım |
| 3 | Adjust nacelle cowling latches | Test/Ayar |
| 4 | Replace fan cowlings | Söküm/Takım |

### 55-00 Stabilizer (2 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Check horizontal stabilizer attachments | Kontrol |
| 2 | Check vertical stabilizer attachments | Kontrol |

### 56-00 Windows (8 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Inspect cockpit windows | Kontrol |
| 2 | Assess any cockpit window damage (buble, scratch, delamination, discoloration etc.) | Kontrol |
| 3 | Replace windshield | Söküm/Takım |
| 4 | Adjust sliding window | Test/Ayar |
| 5 | Inspect passenger cabin windows | Kontrol |
| 6 | Replace cabin window | Söküm/Takım |
| 7 | Assess any cabin window damage (tickness, scratch, delamination, crack, nicks etc.) | Kontrol |
| 8 | Inspect door window | Söküm/Takım |

### 57-00 Wings (6 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Inspect rib | Kontrol |
| 2 | Inspect stringer | Kontrol |
| 3 | Inspect spar | Kontrol |
| 4 | Inspect slats/ flaps | Kontrol |
| 5 | Remove/ install tank manhole cover | Söküm/Takım |
| 6 | Apply sealant inside the wing | Yer işlemleri |

**Turbine Engines** (orijinalde sarı ara başlık; 71-00 ve sonrası)

### 71-00 Power Plant (10 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Build up ECU | Kontrol |
| 2 | Replace engine | Söküm/Takım |
| 3 | Inspect cowlings | Kontrol |
| 4 | Inspect engine mounts | Kontrol |
| 5 | Inspect fire seals | Kontrol |
| 6 | Inspect engine air intake | Kontrol |
| 7 | Assist in dry motoring check | Yer işlemleri |
| 8 | Assist in wet motoring check | Yer işlemleri |
| 9 | Assist in engine start (manual mode) | Yer işlemleri |
| 10 | Troubleshoot | Arıza giderme |

### 72-00 Engine Turbine (10 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace module. | Söküm/Takım |
| 2 | Replace fan blade. | Söküm/Takım |
| 3 | Assess blade FOD | Kontrol |
| 4 | Inspect turbine and combustion chamber (borescope check) | Kontrol |
| 5 | Inspect compressor section (borescope check) | Kontrol |
| 6 | Carry out engine/compressor wash | Yer işlemleri |
| 7 | Engine ground run | Yer işlemleri |
| 8 | Assist run test | Yer işlemleri |
| 9 | Monitor trend/ gas path analysis | Kontrol |
| 10 | Troubleshoot | Arıza giderme |

### 73-00 Fuel and control (9 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace FCU/ MEC/ HMU | Söküm/Takım |
| 2 | Replace Engine Electronic Control Unit (FADEC) | Söküm/Takım |
| 3 | Replace engine fuel pump | Söküm/Takım |
| 4 | Replace fuel nozzles | Söküm/Takım |
| 5 | Replace fuel flowmeter | Söküm/Takım |
| 6 | Clean/replace fuel filters | Yer işlemleri |
| 7 | Adjust FCU or MEC | Test/Ayar |
| 8 | Functional test of FADEC | Test/Ayar |
| 9 | Troubleshoot faulty system | Arıza giderme |

### 74-00 Ignition systems (6 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Perform functional test of the ignition system | Test/Ayar |
| 2 | Check glow plugs/ignitors | Kontrol |
| 3 | Check ignition leads | Kontrol |
| 4 | Check ignition unit | Kontrol |
| 5 | Replace ignition unit | Söküm/Takım |
| 6 | Troubleshoot faulty system | Arıza giderme |

### 75-00 Air (7 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | De-activate/re-activate HP turbine active clerance control timer | Tamir/MEL |
| 2 | Replace HP turbine active clerance control timer | Söküm/Takım |
| 3 | Replace HP turbine active clerance control valve | Söküm/Takım |
| 4 | Replace LP turbine active clerance control valve | Söküm/Takım |
| 5 | De-activate/re-activate engine anti-ice valve | Tamir/MEL |
| 6 | Replace engine anti-ice valve | Söküm/Takım |
| 7 | Functionally check the engine anti-ice system | Test/Ayar |

### 76-00 Engine Controls (8 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Rig thrust lever | Test/Ayar |
| 2 | Rig RPM control | Test/Ayar |
| 3 | Rig HP cock lever | Test/Ayar |
| 4 | Rig power lever | Test/Ayar |
| 5 | Check controls for correct assemly and locking | Kontrol |
| 6 | Check controls for range and direction of movement | Kontrol |
| 7 | Adjust pedestal micro-switches | Test/Ayar |
| 8 | Troubleshoot faulty system | Arıza giderme |

### 77-00 Engine Indicating (9 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Test/replace engine instrument(s) | Söküm/Takım |
| 2 | Check instrument calibration | Kontrol |
| 3 | Replace oil temperature bulb | Söküm/Takım |
| 4 | Replace oil pressure switch | Söküm/Takım |
| 5 | Replace low oil pressure switch | Söküm/Takım |
| 6 | Replace thermocouples | Söküm/Takım |
| 7 | Check EGT limit | Kontrol |
| 8 | Replace speed sensor(s) | Söküm/Takım |
| 9 | Analyse engine vibration | Kontrol |

### 78-00 Exhaust (7 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace jet pipe | Söküm/Takım |
| 2 | Change shroud assembly | Söküm/Takım |
| 3 | Replace common nozzle assembly/ exhaust nozzle | Söküm/Takım |
| 4 | Inspect/replace thrust reverser cowling | Kontrol |
| 5 | Replace thrust reverser component(s) | Söküm/Takım |
| 6 | Deactivate/reactivate thrust reverser | Tamir/MEL |
| 7 | Functionally test of the thrust reverser system operation | Test/Ayar |

### 79-00 Oil (7 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace/ check filter(s) | Söküm/Takım |
| 2 | Change engine oil | Yer işlemleri |
| 3 | Replace oil tank | Söküm/Takım |
| 4 | Replace oil pump | Söküm/Takım |
| 5 | Replace oil cooler | Söküm/Takım |
| 6 | Replace firewall shut off valve | Söküm/Takım |
| 7 | Troubleshoot faulty system | Arıza giderme |

### 80-00 Starting (8 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Replace starter | Söküm/Takım |
| 2 | Replace start relay | Söküm/Takım |
| 3 | Replace start control valve | Söküm/Takım |
| 4 | Check starter oil | Kontrol |
| 5 | Perform start valve manuel operation | Yer işlemleri |
| 6 | Check cranking speed | Kontrol |
| 7 | Manage starter limitation | Test/Ayar |
| 8 | Troubleshoot faulty system | Arıza giderme |

### 82-00 Engine water injection (2 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Check fluid for quality | Kontrol |
| 2 | Trouble shoot faulty system | Arıza giderme |

### 83-00 Accessory gear boxes (2 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Inspect magnetic chip detector | Kontrol |
| 2 | Inspect vibration ısolation system | Kontrol |

### 84-00 Propulsion Augmentation (1 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Functionally check the engine propulsion augmentation | Test/Ayar |

### 61-00 Propeller (12 iş)

| No | Yapılan İşlem | İşlem türü |
| --- | --- | --- |
| 1 | Assemble prop after transportation | Söküm/Takım |
| 2 | Replace propeller | Söküm/Takım |
| 3 | Replace governor | Söküm/Takım |
| 4 | Adjust governor | Test/Ayar |
| 5 | Check operation during ground run | Kontrol |
| 6 | Check track | Kontrol |
| 7 | Check setting of micro switches | Kontrol |
| 8 | Assess the blade damage i.a.w. AMM | Tamir/MEL |
| 9 | Balance prop dynamically | Test/Ayar |
| 10 | Test propeller de-icing system | Test/Ayar |
| 11 | Remove/install spinner | Söküm/Takım |
| 12 | Troubleshoot faulty system | Arıza giderme |
