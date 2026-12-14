# logbook — Proje Temel Raporu

Nov 7, 2026 · @Yakup

## 1. Özet

**Ürün:** Lisans almaya hazırlanan uçak bakım teknisyenlerinin logbook'unu (deneyim kayıt defterini) telefondan, iş yapıldığı anda kaydetmesini sağlayan; sonunda tek tuşla SHGM'nin istediği Excel formatında defteri hazırlayan mobil uygulama.

**Çalışma adı:** logbook. **Model:** ücretsiz uygulama olarak geliştiriliyor; gelir modeli sonra karar verilecek.

**Kime:** B1 veya B2 lisansı için OJT / deneyim kaydı tutan uçak bakım teknisyenleri. Uçak tipi, motor tipi gibi tip eğitimi detayları sonraki aşamada ele alınacak.

**Neden:** Bugün defter Excel'de, genelde vardiya bittikten günler/haftalar sonra, akılda kalan bilgilerle dolduruluyor. Bilgi kayboluyor, hangi chapter'ın eksik olduğu görülmüyor, başvuru öncesi son dakika telaşı yaşanıyor.

**Temel değer önerisi:** *“İşi yaptığın an 30 saniyede kaydet, defterin kendiliğinden dolsun, eksik chapter'ları her an gör.”*

**Uygulamanın üç işi:**

1. **Kaydet** — Chapter → İş → Detaylar → Kaydet.
2. **Takip et** — Defterin genel ve chapter bazında doluluk yüzdesi.
3. **Dışa aktar** — “Deftere Dönüştür” (tam defter) ve “Yapılan İşleri İndir” (yalnızca girilen işler).

## 2. Problem ve kullanıcı

### Bugün nasıl yapılıyor?

- Teknisyen işi yapıyor, iş kartını/work order'ı kapatıyor.
- Bilgileri (tescil, referans, onaylayıcı) bir yere not alıyor ya da hiç almıyor.
- Haftalar sonra büyük Excel dosyasını açıp doğru chapter'ı, doğru satırı bulup elle dolduruyor.
- Başvuruya yaklaşınca hangi chapter'ların eksik kaldığını satır satır sayarak anlıyor.

### Asıl acı noktaları

| Acı | Sonucu |
| --- | --- |
| Bilgi anında kaydedilmiyor | Tescil, referans no, onaylayıcı adı unutuluyor; kayıt eksik ya da tahmini oluyor |
| Excel telefonda kullanışsız | Kayıt bilgisayara ertelendikçe birikiyor |
| İlerleme görünmüyor | Eksik chapter'lar geç fark ediliyor, deneyim dönemi uzuyor |
| Biçim hassas | Satır/sütun kaydıran bir hata defterin bozulmasına yol açıyor |

### Jobs-to-be-Done

- **İşlevsel:** *Bir bakım işini bitirdiğimde, bilgilerini hemen kaydetmek istiyorum ki defterimi sonradan hatırlamaya çalışarak doldurmayayım.*
- **İşlevsel:** *Lisans başvurusuna hazırlanırken, eksik chapter'larımı görmek istiyorum ki o işlere denk geldiğimde (ya da talep ederek) tamamlayayım.*
- **Duygusal:** *Defterimin “hazır ve düzgün” olduğundan emin olmak istiyorum ki başvuruda reddedilme kaygısı yaşamayayım.*

### Segmentler

- **Yeni başlayanlar (OJT / ilk lisans):** En büyük kitle; defter boş, motivasyon yüksek. Takip ekranı bunlar için en değerli kısım.
- **Defteri yarı dolu olanlar:** Mevcut Excel'deki kayıtlarını uygulamaya taşıyamazlarsa uygulamayı kullanmazlar → içe aktarma ileride kritik olabilir (bkz. Bölüm 9).
- **Kategori ekleyenler (ör. B1 sahibi, B2 ekliyor):** Küçük ama net bir ihtiyaç; sadece ilgili kategorinin işlerini görmek istiyorlar.

## 3. Defter formatı ve iş listesi

**Karar (07.11.2026):** Kabul edilebilir, tüm işlerin yazılı olduğu resmi bir Excel bulunana kadar **kendi boş Excel şablonumuzu** oluşturup onun üzerinde çalışıyoruz. Düzen ve iş listesi için referans, taranmış bir B1.1 OJT Record Form örneği (35 sayfa). Formdaki kişisel bilgiler alınmadı; sadece düzen ve iş listesi kullanıldı. Resmi format bulununca şablon ve iş listesi güncellenecek.

### Şablonun bölümleri

| Bölüm | İçerik | Uygulama ne yapacak |
| --- | --- | --- |
| Kapak | **Trainee:** Name/Surname, Date of Birth, Licence No, Licence Category. **Kuruluş:** Maintenance Organization, Approval No, Location, Training Start Date, Training End Date | Profil ve eğitim bilgilerinden doldurur; girilmeyen alanlar boş kalır |
| Görev listesi | Chapter başlık satırları ve altında numaralı işler. B1 için **46 chapter, 441 iş** | Ana kısım: kayıtlar buraya yazılır |
| Additional Tasks | Listede olmayan işler için 40 satır | Kullanıcının “ek iş”leri |

Referans OJT formundaki supervisor/assessor listeleri ve değerlendirme sayfası (Performance Assessment, Listed / Performed / Ratio, Task Assessment, Result) OJT dökümanına özel; B1 ve B2 defterinde yok, şablona alınmadı.

### Görev listesi sütunları

| Sütun | Kaynağı | Not |
| --- | --- | --- |
| No | Katalog | Her chapter içinde 1'den başlar |
| Chapter No | Katalog | Listede chapter başlık satırında; Additional Tasks'ta her satırda |
| Task | Katalog | İş açıklaması (İngilizce), bazen iki satır |
| Date (DD/MM/YY) | Kayıt |  |
| Location | Kayıt | Dar sütun; pratikte 3 harfli kod (IST gibi) |
| A/C Type | Kayıt |  |
| Registration | Kayıt |  |
| Maintenance Record Reference | Kayıt | İki satır olabiliyor (iş emri + task card no) |
| Trainee Name & Signature | Profil | Uygulama adı yazar, imza elle |
| Supervisor (Sign & Stamp) | Kayıt | Uygulama onaylayıcının adını yazar, imza ve kaşe elle |

### B1 iş listesi: chapter'lar ve örnek işler

Taramadan okundu. Chapter başına iş sayılarının toplamı formdaki “Listed: 441” ile tutuyor. Tam liste Faz 0'da çıkarılacak.

| Chapter | Ad | İş | Örnek işler |
| --- | --- | --- | --- |
| 05 | Time limits/Maintenance checks | 9 | Perform preflight/daily check · Check aircraft against equipment list |
| 06 | Dimensions/Areas | 2 | Locate component(s) by zone/station number · Perform symmetry check |
| 07 | Lifting and Shoring | 3 | Assist in: Jack aircraft main or nose wheel · Assist in: Jack complete aircraft |
| 08 | Levelling/Weighing | 3 | Manage leveling of aircraft · Assist in weighing of aircraft |
| 09 | Towing and Taxiing | 3 | Prepare for aircraft towing · Be part of aircraft towing team (on ground) |
| 10 | Parking and Mooring | 3 | Park, secure and cover aircraft · Secure engine rotor blades |
| 11 | Placards and Markings | 2 | Check aircraft for correct placards · Check aircraft for correct markings |
| 12 | Servicing | 12 | Refuel aircraft (pressure) · Check/adjust tire pressures |
| 20 | Standard Practices | 9 | Check bonding · Repair faulty wiring |
| 21 | Air Conditioning | 18 | Check operation of air conditioning system · Replace flow control valve |
| 22 | Auto Flight | 5 | Check flight management systems · Install hydraulically servos |
| 23 | Communications | 9 | Replace HF/VHF com unit · Check ELT for compliance with regulations |
| 24 | Electrical Power | 21 | Assist in: Charge Ni-Cad battery · Replace IDG/CSD filter |
| 25 | Equipment/Furnishings | 22 | Replace crew seats · Check escape slide pressure |
| 26 | Fire Protection | 8 | Check engine fire bottle contents · Replace fire bottle squib |
| 27 | Flight Controls | 19 | Perform flaps & slats operation · Functionally test the primary flight controls |
| 28 | Fuel | 20 | Inspect the tank venting system · Drain water from the tank |
| 29 | Hydraulics | 21 | Pressurize/depressurize the hydraulic reservoir · Replace engine-driven pump |
| 30 | Ice and Rain Protection | 9 | Replace anti-ice/de-ice valve · Replace wiper motor |
| 31 | Indicating/Recording Systems | 13 | Replace flight data recorder · Bite test of the ECAM/EICAS |
| 32 | Landing Gear | 26 | Perform operational test of the landing gear & doors · Replace brake unit |
| 33 | Lights | 9 | Replace rotating beacon · Replace landing lights |
| 34 | Navigation | 9 | Check navigation instruments in the flight compartment · Align IRS system |
| 35 | Oxygen | 12 | Inspect on-board oxygen equipment · Replace crew oxygen cylinder |
| 36 | Pneumatic Systems | 13 | Replace precooler · Check pneumatic system pressure |
| 38 | Water/Waste | 14 | Pressurize water tank manually · Replace water tank filter |
| 45 | Central Maintenance System | 4 | Retrieve data from central maintenance unit · Print out last leg report |
| 49 | APU | 11 | Start and shut-down the APU · Remove/install the APU |
| 51 | Structures | 5 | Assess any damage on metallic materials (dent/gouge/scratch/crack) · Treat corrosion |
| 52 | Doors | 20 | Inspect passenger cabin door i.a.w. AMM · Check operation of emergency exits |
| 53 | Fuselage | 4 | Remove/install radome · Check/replace fuselage drain |
| 54 | Nacelles/Pylons | 4 | Inspect corrosion on pylon · Adjust nacelle cowling latches |
| 55 | Stabilizer | 2 | Check horizontal stabilizer attachments · Check vertical stabilizer attachments |
| 56 | Windows | 8 | Inspect cockpit windows · Replace windshield |
| 57 | Wings | 6 | Inspect rib · Inspect slats/flaps |
| 71 | Power Plant | 10 | Replace engine · Inspect engine mounts |
| 72 | Engine Turbine | 10 | Replace fan blade · Inspect turbine and combustion chamber (borescope check) |
| 73 | Fuel and Control | 9 | Replace FCU/MEC/HMU · Clean/replace fuel filters |
| 74 | Ignition Systems | 6 | Perform functional test of the ignition system · Check glow plugs/ignitors |
| 75 | Air | 7 | Replace HP turbine active clearance control timer · Replace engine anti-ice valve |
| 76 | Engine Controls | 8 | Rig thrust lever · Check controls for correct assembly and locking |
| 77 | Engine Indicating | 9 | Test/replace engine instrument(s) · Check EGT limit |
| 78 | Exhaust | 7 | Replace jet pipe · Inspect/replace thrust reverser cowling |
| 79 | Oil | 7 | Replace/check filter(s) · Change engine oil |
| 80 | Starting | 8 | Replace starter · Check cranking speed |
| 83 | Accessory Gear Boxes | 2 | Inspect magnetic chip detector · Inspect vibration isolation system |
|  | **Toplam** | **441** |  |

**Gözlemler**

- En kalabalık chapter'lar: 32 Landing Gear (26), 25 Equipment/Furnishings (22), 24 Electrical Power ve 29 Hydraulics (21'er). En az: 06, 11, 55, 83 (2'şer).
- Motor chapter'ları (71–80, 83) toplam 83 iş; B1 listesinin yaklaşık beşte biri. B2 listesinde bu bölümün çok daha küçük, avionik chapter'larının (22, 23, 31, 34) daha büyük olması beklenir.
- “Troubleshoot faulty system” neredeyse her sistem chapter'ının son işi; aramada ve “ortak işleri taşı”da chapter ile birlikte değerlendirilmeli, tek başına eşsiz değil.
- Bazı açıklamalarda “Assist in:”, “Be part of” gibi ifadeler var: katılım düzeyi işin metninde, ayrı alan değil.

### B2 listesi

Elimizde yok. B2 için de aynı şablon kullanılacak; sadece iş listesi farklı olacak. B2 örneği gelene kadar uygulama B1 listesiyle geliştirilir, B2 seçeneği “yakında” olarak görünür.

**Başarı kriteri:** B1 kataloğunda 46 chapter ve 441 iş var; chapter başına iş sayıları yukarıdaki tabloyla aynı; üretilen Excel yazdırıldığında referans formla aynı düzende görünüyor.

## 4. MVP kapsamı

### MVP'de olanlar

1. **Giriş (onboarding)** — defter seçimi (B1 veya B2) ve ad soyad.
2. **İş ekle** — Chapter → İş → Detaylar → (isteğe bağlı) Fotoğraf → Kaydet.
3. **Ek iş ekle** — listede olmayan bir işi chapter no ve açıklamayla kaydetme (formun Additional Tasks bölümü).
4. **İş arama** — tüm chapter'larda iş adı, no ve chapter ile arama.
5. **Task card fotoğrafı** — kayda isterse fotoğraf ekleme.
6. **Aktif / pasif kayıtlar** — aynı işe birden fazla kayıt, biri aktif.
7. **İlerleme** — genel doluluk yüzdesi ve chapter bazında doluluk.
8. **Kayıtlarım** — liste, düzenle, sil, aktif kaydı değiştir.
9. **Defter** — “Deftere Dönüştür” ve “Yapılan İşleri İndir”.
10. **Ayarlar** — trainee bilgileri, eğitim bilgileri, onaylayıcılar, yedek al / geri yükle.

### Kayıt alanları

OJT formundaki sütunlara göre sadeleşti.

| Alan | Giriş şekli | Kural |
| --- | --- | --- |
| Tarih | Tarih seçici | Zorunlu; varsayılan bugün, gelecek tarih seçilemez |
| Location | Kısa kod + son kullanılanlar | Zorunlu; büyük harf, en fazla 4 karakter önerilir (IST, SAW) |
| A/C Type | Liste + serbest metin | Zorunlu; son kullanılan tip önceden dolu gelir |
| Registration | Metin + son kullanılanlar | Zorunlu; otomatik büyük harf |
| Maintenance Record Reference | Metin, en fazla 2 satır | İsteğe bağlı |
| Supervisor | Kayıtlı onaylayıcılardan seç / yeni ekle | Zorunlu; kayıtlı listeden seçilir ya da adı soyadı yazılır |
| Fotoğraf | Kamera / galeri | İsteğe bağlı, en fazla 3 |

Trainee adı kayıtta sorulmaz; profilden otomatik yazılır.

**Ek iş** için ayrıca: Chapter No (zorunlu, iki haneli ATA) ve Task açıklaması (zorunlu, serbest metin).

**Formdan çıkan alanlar:** Bakımın tipi, zaman (adam/saat), kullanılan imtiyaz, işlem türü ve faaliyet türü bu formda olmadığı için MVP'den çıkarıldı. Resmi format bunları isterse geri eklenir.

### MVP'de bilerek olmayanlar

Hesap/giriş, bulut senkronizasyonu, onaylayıcıya dijital onay, mevcut Excel'den içe aktarma, B1–B2 arası “ortak işleri taşı” (veri modeli hazır, buton sonra), uçak/motor tipine özel OJT listeleri.

## 5. Veri modeli

Uygulama iki sabit katalogla çalışır: **B1** ve **B2**. Kurum, uçak tipi ve motor tipine göre ayrışan listeler (form tanımları) bu aşamada yok; sonra detaylandırılacak.

| Tablo | Alanlar | Not |
| --- | --- | --- |
| **Catalog** | kod (B1 / B2), sürüm | Uygulamayla gelen JSON |
| **Chapter** | id, catalog, ata\_no (05, 06…), ad, sıra | B1: 46 chapter |
| **Task** | id, catalog, chapter\_id, no (chapter içi), açıklama, uzun\_mu, **ortak\_anahtar** | B1: 441 iş |
| **Logbook** | id, catalog, oluşturma, aktif\_mi | Kullanıcının defteri; B1 ve B2 için ayrı |
| **Entry** | id, logbook\_id, task\_id, tarih, location, ac\_type, registration, kayit\_ref, supervisor\_id, **aktif\_mi**, oluşturma, güncelleme | Listedeki işlerin kayıtları |
| **ExtraTask** | id, logbook\_id, chapter\_no, açıklama, tarih, location, ac\_type, registration, kayit\_ref, supervisor\_id, sıra | Additional Tasks; aktif/pasif yok |
| **Supervisor** | id, ad\_soyad, son\_kullanım | Kayıt formunda hızlı seçim için |
| **EntryPhoto** | id, entry\_id veya extra\_task\_id, dosya\_yolu, sıra | Telefonda saklanır |
| **Profile** | ad\_soyad, doğum\_tarihi, lisans\_no, lisans\_kategorisi | Kapak: Trainee |
| **TrainingInfo** (deftere bağlı) | kuruluş, onay\_no, location, başlangıç\_tarihi, bitiş\_tarihi | Kapak: kuruluş bilgileri |
| **Lookup** | tür (location / tip / tescil), değer, son\_kullanım | Otomatik tamamlama |

### Kurallar

- **Bir işte en fazla bir aktif kayıt.** Veritabanında `(logbook_id, task_id) WHERE aktif_mi = 1` tekil indeksiyle garanti edilir.
- **Yüzdeler ve defter çıktıları sadece aktif kayıtları kullanır.**
- **Ek işler yüzdeye girmez.** Yüzde = aktif kaydı olan iş / katalogdaki iş sayısı (B1: 441).
- **Ek iş kapasitesi 40.** Aşılırsa Excel'de Additional Tasks bölümü uzatılır.
- **Kayıtlar deftere bağlıdır.** B1'den B2'ye geçmek yeni bir defter açar; eskisi silinmez.

### “Ortak işleri taşı” için hazırlık (B1 ↔ B2)

- Her task'ın bir `ortak_anahtar` alanı olur; B1 ve B2 kataloğunda aynı işi temsil eden task'lar aynı anahtarı taşır.
- Numaralar büyük ihtimalle aynı değil. Katalog scripti aynı chapter'daki açıklamaları karşılaştırıp **eşleşme önerileri** üretir; sen onayladıklarına anahtar verilir. “Troubleshoot faulty system” gibi her chapter'da tekrar eden işler sadece aynı chapter içinde eşleştirilir.
- Buton ileride: kaynak defterdeki aktif kayıtlardan hedef katalogda eşi olanları kopyalar; hedefte aktif kayıt varsa kopya pasif gelir.

### Katalog sürümleri

Kataloglar koda gömülmez: `catalog_b1_v1.json`, `catalog_b2_v1.json`. Resmi format bulunup liste değiştiğinde yeni sürüm gelir; kayıtlar task\_id ve `ortak_anahtar` üzerinden yeni sürüme taşınır, karşılığı kalmayanlar “eşleşmeyen kayıtlar” listesine düşer.

## 6. Excel üretimi

İki çıktı da OJT Record Form düzenini taşır ve **yalnızca aktif kayıtları** kullanır.

### Önce: kendi Excel şablonumuz

Şablonu biz kuruyoruz; referans formun düzenini izler ama kurum logosu ve form numarası taşımaz. B1 ve B2 aynı şablonu kullanır, sadece iş listesi ve başlık değişir.

| Excel sayfası | Düzen |
| --- | --- |
| Cover | Trainee + kuruluş bilgileri |
| Tasks | Chapter başlık satırları (gri zemin) + iş satırları; sütun başlıkları her basılan sayfada tekrar eder |
| Additional Tasks | 40 boş satır |

Yazdırma: A4 yatay; üst bilgi “B1 OJT RECORD FORM” (B2'de “B2 …”), alt bilgi “Page X / Y”. Resmi format bulunursa bu şablon onunla değiştirilir; uygulama tarafında sadece şablon dosyası ve hücre eşlemesi değişir.

### “Deftere Dönüştür” — tam form

1. **Cover:** Profil (ad soyad, doğum tarihi, lisans no, kategori) ve eğitim bilgileri (kuruluş, onay no, location, başlangıç/bitiş tarihi) yazılır; girilmeyen alanlar boş kalır.
2. **Tasks:** Listedeki tüm işler yazılıdır (B1: 441). Aktif kaydı olan işlerin Date, Location, A/C Type, Registration, Maintenance Record Reference sütunları doldurulur; Trainee sütununa kullanıcının adı, Supervisor sütununa onaylayıcının adı yazılır. İmzalar elle.
3. **Additional Tasks:** Ek işler sırayla yazılır (No, Chapter No, Task ve kayıt alanları).

### “Yapılan İşleri İndir” — Yol B

Aynı şablon, sadece yapılanlar:

1. Cover aynı şekilde doldurulur.
2. Tasks sayfasında yalnızca aktif kaydı olan işler, kendi chapter başlıklarının altında yazılır. **İş numaraları değişmez** (05-00 / 7 yine 7 olarak görünür); böylece tam formla karşılaştırmak kolay olur. Kaydı olmayan chapter'ların başlığı yazılmaz.
3. Additional Tasks tam formdaki gibi.

### Hücre kuralları

- **Tarih:** gerçek tarih değeri, hücre biçimi `dd/mm/yy` (formun başlığı DD/MM/YY).
- **Registration, Location:** büyük harf.
- **Maintenance Record Reference:** iki satıra kadar, hücre içinde satır sonu ile.
- **Supervisor sütunu:** sadece ad soyad; kaşe için yer kalacak şekilde sola yaslı ve küçük punto.
- Fotoğraflar Excel'e girmez.

### Satır yüksekliği

İş açıklamaları ve referanslar iki satıra kayabilir. Şablonda her iş satırının yüksekliği, işe yazı ve imza için yer kalacak şekilde sabit ve geniş tutulur (taramada bir satır yaklaşık iki satır metin + imza alıyor). Katalog scripti uzun açıklamalı satırları işaretler; bu satırlar daha yüksek yapılır.

### Dosya adları

- Tam form: `Logbook_B1_AdSoyad_07112026.xlsx`
- Yapılanlar: `Logbook_B1_Yapilanlar_AdSoyad_07112026.xlsx`

### Teknik yöntem

Şablon bizim kontrolümüzde kurulacağı için yazılacak her hücre önceden bilinir. En sağlam yol yine şablonu ZIP olarak açıp sayfa XML'indeki hazır hücrelere değer yazmak. “Yapılanlar” çıktısında Tasks sayfası satır satır üretilir; bunun için şablonda bir “chapter başlık satırı” ve bir “iş satırı” örneği bulunur, motor bunları kopyalar.

## 7. İlerleme takibi

### Hesaplama kuralları

- **Genel yüzde** = aktif kaydı olan iş sayısı / defterdeki toplam iş sayısı (B1: 441).
- **Pasif kayıtlar ve ek işler yüzdeye girmez.** Ek işler ayrı bir sayı olarak gösterilir (“+8 ek iş”).
- **Chapter yüzdesi** = o chapter'da aktif kaydı olan iş / o chapter'ın iş sayısı.
- Yüzdeler tam sayıya yuvarlanır; %100 sadece gerçekten tüm işler doluysa gösterilir.
- Yüzdeler sadece uygulamada gösterilir; Excel çıktısına yazılmaz.

### Genel ekran

- Büyük halka grafik: **%53**, altında `234 / 441 iş`.
- Üç küçük kutu: bu ay eklenen iş, tamamlanan chapter, ek iş sayısı.
- “En eksik 3 chapter” kartı: kullanıcıya hangi işlere denk gelmesi gerektiğini söyler.

### Chapter ekranı

- Her chapter için yatay çubuk: `ATA 32 Landing Gear — 7/10 (%70)`.
- Sıralama seçeneği: chapter sırası / en eksikten en doluya.
- Chapter'a dokununca iş listesi açılır: yapılanlar ✓, yapılmayanlar gri. Yapılmamış işe dokunmak doğrudan o işin kayıt formunu açar.

## 8. Tasarım, mekanikler ve işleyiş

Bu bölüm geliştirme sırasında referans alınacak davranış kitabıdır. Bir ekranın nasıl davranacağı konusunda şüphe olursa buraya bakılır.

### 8.1 Tasarım ilkeleri

1. **Hangarda, tek elle, eldivenle kullanılabilir olmalı.** Dokunma alanları en az 48 dp, ana butonlar ekranın alt yarısında, başparmakla ulaşılabilir yerde.
2. **Az yazı, çok seçim.** Her alanda önce son kullanılan değerler ve seçim çipleri; klavye son çare.
3. **Yüksek kontrast.** Hangar ışığında ve dış mekanda okunabilir; açık ve koyu tema.
4. **Her an nerede olduğunu bil.** Üst çubukta her zaman seçili defter rozeti (B1 / B2) görünür.
5. **Geri alınabilir hatalar.** Silme işlemlerinde “Geri al” bildirimi (5 sn); kalıcı silme ondan sonra.
6. **Dil:** Türkçe arayüz; iş açıklamaları şablondaki dilde (muhtemelen İngilizce) gösterilir.

**Renk ve etiket sistemi**

| Öğe | Görünüm |
| --- | --- |
| Aktif kayıt | Yeşil nokta + “Aktif” |
| Pasif kayıt | Gri, soluk + “Pasif” |
| Yapılmamış iş | Gri boş daire |
| Yapılmış iş | Yeşil ✓ |
| İş tipi | Renkli küçük çip: Inspection, R/I, Servicing, Test… (her tipe sabit bir renk) |
| Fotoğrafı olan kayıt | Küçük kamera simgesi |

### 8.2 Navigasyon

Alt menüde dört sekme, sağ üstte Ayarlar dişlisi:

| Sekme | İçerik |
| --- | --- |
| **İş Ekle** (açılış ekranı) | Arama + chapter listesi |
| **İlerleme** | Genel yüzde, chapter çubukları |
| **Kayıtlarım** | Tüm kayıtlar, tarihe göre |
| **Defter** | İki dışa aktarım butonu |

### 8.3 İlk açılış (onboarding)

1. **Karşılama:** Tek ekran, tek cümle: “İşi yaptığın an kaydet, defterin kendiliğinden dolsun.” → Başla.
2. **Defter seçimi:** İki büyük kart: **B1** (46 chapter · 441 iş) ve **B2**. B2 listesi gelene kadar B2 kartı “yakında” etiketiyle pasif. Seçim zorunlu.
3. **Ad soyad (isteğe bağlı):** “Defterde adın yazsın mı?” + “Şimdi değil”. Diğer bilgiler (doğum tarihi, lisans no, kuruluş…) Ayarlar'a bırakılır.
4. Doğrudan **İş Ekle** ekranı açılır.

Onboarding 30 saniyeyi geçmemeli. İzin istemleri (kamera, galeri) onboarding'de değil, ilk fotoğraf eklenirken sorulur.

### 8.4 İş Ekle ekranı

- Üstte sabit **arama kutusu**: “İş, no veya chapter ara”.
- Altında **chapter listesi**: `05-00 · Time limits/Maintenance checks · 4/9` ve ince ilerleme çubuğu.
- Listenin başında “Son kullandıkların” satırı: son 3 chapter.
- Listenin en altında **“+ Listede olmayan bir iş ekle”** → Ek iş formu (8.6). Arama sonuç vermediğinde de aynı seçenek çıkar.

**Arama davranışı**

- Her harfte sonuç güncellenir (300 ms gecikme ile).
- Eşleşme alanları: iş açıklaması, index no, ATA no, chapter adı.
- Büyük/küçük harf ve Türkçe karakter duyarsız (`i/İ/ı/I` aynı sayılır).
- Birden çok kelime: hepsini içerenler (`wheel remove` → “Main wheel removal/installation”).
- Sonuç satırı: iş adı, chapter etiketi, iş tipi çipi, yapıldıysa ✓.
- Sonuç yoksa: “Bu defterde eşleşen iş yok” mesajı.

### 8.5 İş listesi (chapter içi)

- Index sırasıyla işler; filtre çipleri: Tümü / Yapılmadı / Yapıldı.
- Yapılmamış işe dokununca → boş kayıt formu.
- Yapılmış işe dokununca → **İş detayı** (kayıtları ve aktif seçimi, bkz. 8.7).

### 8.6 Kayıt formu

- Üstte seçili işin adı, no'su ve chapter'ı (değiştirilemez şerit).
- Alanlar Bölüm 4'teki sırayla; her alan önceki kayıttan **son değerle önceden dolu** gelir (tarih hariç; tarih her zaman bugün).
- **Location:** son kullanılan kodlar çip olarak (IST, SAW…); otomatik büyük harf.
- **A/C Type:** formun uçak tipiyle dolu gelir; değiştirilebilir.
- **Registration:** son kullanılan tesciller çip olarak; otomatik büyük harf.
- **Maintenance Record Reference:** iki satıra kadar; isteğe bağlı.
- **Supervisor:** kayıtlı onaylayıcılar listesi + “Yeni kişi” (sadece ad soyad). Seçilen ad Excel'de Supervisor (Sign & Stamp) sütununa yazılır.
- **Fotoğraf:** formun altında “+ Task card fotoğrafı ekle” kutusu (isteğe bağlı, bkz. 8.8).
- **Kaydet** butonu altta sabit; zorunlu alanlar dolmadan pasif ve eksik alan kırmızı işaretlenir.
- Form yarım kalırsa taslak saklanır; aynı işe dönülünce “Yarım kalan kaydın var, devam et?” sorulur.

**Ek iş formu (Additional Tasks)**

- Aynı form, üstteki iş şeridi yerine iki alan: **Chapter No** (iki haneli sayı, chapter listesinden de seçilebilir) ve **Task** (serbest metin, büyük harfe çevrilmez).
- Ek işlerde aktif/pasif yoktur; her biri ayrı satırdır.
- Ek işler iş listesinde ilgili chapter'ın altında “Ek” etiketiyle görünür ama chapter yüzdesini değiştirmez.
- 40 ek işe yaklaşınca (35+) bilgi: “Formdaki ek iş sayfaları dolmak üzere; Excel'e ek sayfa eklenecek.”
- Kaydetmeden önce benzer bir iş listede varsa öneri: “Bu iş listede var olabilir: Replace HF/VHF com unit (23-00 / 1). Onu mu seçmek istersin?” Bu, yüzdeye girmesi gereken işlerin yanlışlıkla ek iş olarak girilmesini önler.

**Kaydettikten sonra** alt panel açılır:

- “Kaydedildi ✓”
- **Aynı detaylarla başka iş ekle** → iş seçime döner; tarih, location, A/C type, registration ve supervisor korunur, referans temizlenir.
- **Bitti** → İş Ekle ekranına döner.

### 8.7 Aktif / pasif kayıt mekaniği

Aynı iş farklı zamanlarda birden çok kez yapılabilir ve kaydedilebilir; ama defterde tek satır olduğu için **sadece biri aktif** olur.

**Kurallar**

1. Bir işin **ilk kaydı otomatik aktif** olur.
2. Zaten aktif kaydı olan bir işe yeni kayıt eklenirken formun üstünde bilgi şeridi çıkar: *“Bu işin aktif bir kaydı var (12.10.2026, TC-JNA). Yeni kayıt pasif olarak eklenecek.”* ve bir anahtar: **“Bu kaydı aktif yap”** (varsayılan kapalı).
3. Kullanıcı bir kaydı aktif yaptığında o işin önceki aktif kaydı **otomatik pasife** düşer. Aynı anda iki aktif olamaz.
4. Pasif kayıtlar yüzdelere ve defter çıktılarına **girmez**; sadece uygulamada saklanır.
5. **Aktif kayıt silinirse:** o işin başka kaydı varsa kullanıcıya “Hangisi aktif olsun?” diye sorulur (varsayılan: en yeni kayıt). Başka kayıt yoksa iş “yapılmadı” durumuna döner.
6. Pasif kayıt silinirse aktif kayıt etkilenmez.

**İş detayı ekranı**

- Üstte iş adı, altında o işin tüm kayıtları kart olarak (yeniden eskiye).
- Aktif kart en üstte, yeşil çerçeve ve “Aktif – deftere yazılacak” etiketiyle.
- Pasif kartlarda “Aktif yap” butonu.
- Altta “+ Bu işe yeni kayıt ekle”.

### 8.8 Fotoğraf sistemi

- Kaynak: kamera veya galeri; kayıt başına en fazla 3 fotoğraf.
- Kaydetmeden önce sıkıştırılır: uzun kenar en fazla 1600 px, JPEG kalite \~%80 (foto başına \~300–500 KB).
- Fotoğraflar uygulamanın kendi klasöründe saklanır, telefonun galerisine kopyalanmaz.
- Kayıt kartında küçük önizleme; dokununca tam ekran, yakınlaştırma, sil.
- Kayıt silinince fotoğrafları da silinir.
- Fotoğraflar Excel'e girmez; **yedek dosyasına girer** (kullanıcı yedek alırken “fotoğrafları dahil et” seçebilir, varsayılan açık).
- İlk fotoğraf eklenişinde tek seferlik not: *“Task card'larda kurum bilgisi olabilir; fotoğraflar sadece telefonunda saklanır.”*

### 8.9 Kayıtlarım ekranı

- Tarihe göre gruplanmış liste (Bu hafta / Bu ay / Daha eski).
- Satır: tarih, iş adı, tescil, süre, aktif/pasif rozeti, foto simgesi.
- Filtre: Tümü / Aktif / Pasif; chapter filtresi.
- Satıra dokun → düzenle; sola kaydır → sil (geri al bildirimiyle).

### 8.10 Defter ekranı

- Üstte özet: `B1 · 234 / 441 iş · %53 · 8 ek iş`.
- **Deftere Dönüştür** (birincil buton) ve **Yapılan İşleri İndir** (ikincil buton), her birinin altında bir cümlelik açıklama.
- Kapak eksikse uyarı (engellemez): *“Kapakta boş kalacak alanlar: Doğum tarihi, Lisans no, Eğitim başlangıç tarihi.”* + “Ayarlar'da doldur”.
- Hiç aktif kayıt yoksa “Yapılan İşleri İndir” pasif.
- Butona basınca: kısa yükleme göstergesi → paylaşım menüsü.
- Ekranın altında sabit not: *“İmza ve kaşeler çıktı alındıktan sonra elle atılır.”*

### 8.11 Ayarlar

- **Trainee bilgileri:** Ad soyad, doğum tarihi, lisans no, lisans kategorisi (kapağa yazılır).
- **Eğitim bilgileri** (deftere özel): bakım kuruluşu, onay no, location, eğitim başlangıç ve bitiş tarihi.
- **Onaylayıcılar:** ad soyad; düzenle / birleştir (aynı kişi iki farklı yazımla girildiyse) / sil.
- **Defter: seçili defter (B1 / B2) ve “Defter** değiştir”. Değiştirmede uyarı: *“Mevcut kayıtların silinmez; istediğin zaman geri dönebilirsin.”* İleride “Ortak işleri taşı” butonu burada olacak.
- **Kayıtlı listeler:** location, uçak tipleri, tesciller — düzenle / sil.
- **Yedekleme:** “Yedek al” (tek `.zip`: veriler + fotoğraflar) ve “Yedekten geri yükle”. Son yedek tarihi gösterilir; 30 günden eskiyse İlerleme ekranında nazik hatırlatma.
- **Tema:** açık / koyu / sistem.
- **Hakkında:** sürüm, katalog sürümü, iletişim.

### 8.12 Boş durumlar ve uç durumlar

| Durum | Davranış |
| --- | --- |
| Hiç kayıt yok | İlerleme: “Henüz kayıt yok — ilk işini ekle” + buton |
| Gelecek tarih seçimi | Engellenir |
| Çok eski tarih (2 yıldan önce) | Onay sorulur, engellenmez |
| Aynı gün, aynı tescil, aynı iş ikinci kez | “Aynı kaydı tekrar mı giriyorsun?” uyarısı |
| Yedekten geri yükleme | Mevcut verinin üzerine yazacağı açıkça söylenir, onay istenir |
| Uygulama güncellemesiyle katalog değişirse | Kayıtlar task\_id ile eşleştirilir; karşılığı kalmayan kayıtlar “Eşleşmeyen kayıtlar” listesinde gösterilir, silinmez |
| Depolama dolu (fotoğraf) | Fotoğraf eklenmez, kayıt yine kaydedilir, uyarı verilir |

## 9. Varsayımlar, riskler ve itirazlar

| # | Varsayım | Güven | Yanlışsa ne olur | En ucuz test |
| --- | --- | --- | --- | --- |
| 1 | Kendi şablonumuz, resmi format bulunana kadar iş görür | Orta | Kullanıcı çıktıyı kurumuna teslim edemez, sadece takip için kullanır | Bir OJT sorumlusuna örnek çıktı göster |
| 2 | Resmi format gelince geçiş kolay olur | Orta | Kayıtlar yeni listeye taşınamaz | Katalog sürümleme ve `ortak_anahtar` ile bunu baştan tasarla (Bölüm 5) |
| 3 | 441 iş taramadan hatasız aktarılabilir | Orta | Eksik/yanlış iş, yanlış yüzde | OCR + elle kontrol; chapter başına iş sayısını Bölüm 3 tablosuyla karşılaştır |
| 4 | B2 listesi bulunabilir | Orta | B2 kullanıcıları bekler | B2 OJT formu olan birinden örnek iste |
| 5 | Teknisyenler işi yaptığı anda telefondan kaydeder | Orta | Uygulama sadece çıktı aracı olur | 5 teknisyene 2 hafta prototip kullandır |
| 6 | Veri sadece telefonda tutulabilir | Orta | Telefon kaybolursa aylarca tutulan kayıt gider | Yedekleme MVP'de |
| 7 | Aktif/pasif mantığı kullanıcıya açıktır | Orta | Kullanıcı pasif kaydın deftere girmediğini fark etmez | Betada “hangi kayıt deftere yazılacak?” diye sor |

### En riskli varsayım: #2

Şimdilik kendi şablonumuzla ilerliyoruz; asıl risk resmi format geldiğinde iş listesinin değişmesi. Bu yüzden katalog sürümlemesi ve eski kayıtları yeni listeye eşleştirme ilk sürümden itibaren veri modelinde var. Kendi şablonumuz kurum logosu taşımadığı için telif sorunu yok.

### Veri kaybı

Vardiya takvimi kaybolursa yeniden oluşturulur; ama aylarca tutulan deneyim kaydı ve task card fotoğrafları geri gelmez. Bu yüzden yedekleme MVP'de ve 30 günlük hatırlatma var (bkz. 8.11).

### Fotoğraf boyutu

300 kayıt × 2 foto × \~400 KB ≈ 240 MB. Sıkıştırma bu yüzden zorunlu; yedek dosyası da büyüyeceği için “fotoğrafları dahil et” seçeneği var.

### Şeytanın avukatı

- *“Teknisyen zaten Excel'i doldurabiliyor, neden uygulama indirsin?”* → Cevap hızda ve takipte. Giriş 30 saniyenin altına inmezse bu itiraz haklı çıkar.
- *“Kurumlar kendi dijital sistemlerini kullanıyor.”* → Bazı bakım kuruluşları OJT kayıtlarını kendi sistemlerinde tutuyor olabilir; bu segmenti öğrenmek gerek.
- *“Task card'lar kurum içi belge.”* → Fotoğraflar sadece telefonda kaldığı sürece sorun sınırlı; buluta taşıma gündeme gelirse gizlilik metni ve kullanıcı tercihi şart.

## 10. Fikir havuzu: MVP sonrası

Değerlendirilmemiş, ham fikirler. İş arama ve fotoğraf ekleme MVP'ye taşındı.

**Defterler arası**

- **Ortak işleri taşı** (B1 → B2 ve tersi). Veri modeli MVP'de hazır (Bölüm 5).

**Hızlı giriş**

- Vardiya modu: bir kez uçak/tescil/onaylayıcı gir, o vardiyada sadece iş seç.
- Task card fotoğrafından tescil ve referans no'yu otomatik okuma.
- Ana ekran widget'ı: tek dokunuşla “iş ekle”.
- Bakım tipi listesini genişletme (B check, Weekly, Daily, Transit…).

**Takip ve motivasyon**

- Eksik chapter'lara göre öneri: “Bugün A Check varsa ATA 12 ve 21'deki eksiklerini tamamlayabilirsin.”
- Hedef tarih: “Başvurum Haziran'da” → haftalık hedef.

**Onay ve çıktı**

- Onaylayıcıya kayıt özeti gönderme (WhatsApp mesajı), imzaya gitmeden kontrol.
- PDF çıktı (yazdırmaya hazır).

**Veri**

- Mevcut Excel defterini içe aktarma.
- Bulut yedekleme ve çoklu cihaz.

**Ekosistem**

- SLOT entegrasyonu: vardiya bitişinde “bugün defterine iş ekledin mi?” hatırlatması.
- Kurum sürümü: OJT sorumlusu ekibindeki adayların ilerlemesini görür.

**Gelir modeli**

Şimdilik ücretsiz geliştiriliyor. Karar verildiğinde kod tarafında sadece “bu özellik kilitli mi?” kontrolü eklenecek; MVP'de buna yer hazırlamaya gerek yok.

## 11. Teknik mimari ve yol haritası

### Mimari

- **Flutter**, Android öncelikli, iOS aynı kod tabanından.
- **Yerel veritabanı:** SQLite (drift). Aktif kayıt kuralı veritabanı indeksiyle garanti altında.
- **Kataloglar:** `catalog_b1_vN.json` ve `catalog_b2_vN.json` (chapter'lar ve işler) + tek Excel şablonu (asset).
- **Excel motoru:** ayrı modül; giriş = aktif kayıtlar + ek işler + profil + eğitim bilgileri + katalog, çıkış = `.xlsx`. Arayüzden bağımsız, birim testli.
- **Fotoğraf:** `image_picker` + sıkıştırma; uygulama klasöründe dosya, veritabanında yol.
- **Arama:** katalog küçük olduğu için bellekte, Türkçe karakter normalleştirmesiyle.
- **Yedek:** `.zip` (JSON + fotoğraflar), sistem paylaşım menüsüyle.
- **Sunucu yok** (MVP).
- **Yardımcı araçlar (bilgisayarda):** taramadan iş listesi çıkarma (kontrol tablosu) ve tablodan katalog JSON'u üreten script.

### Aşamalar

**Faz 0 — Şablon analizi ve Excel denemesi**

1. **B1 iş listesini dijitalleştir:** Taramadaki 441 işi bir kontrol tablosuna (chapter, no, açıklama) çıkar; sen sayfa sayfa kontrol et.
2. **B1 katalog JSON'unu üret;** chapter başına iş sayılarını Bölüm 3 tablosuyla karşılaştır.
3. **Excel şablonunu kur:** Cover, Tasks, Additional Tasks.
4. **Deneme:** 20 sahte kayıt + 3 ek işle tam defter ve “Yapılanlar” çıktısı üret, yazdır, referans taramayla yan yana koy.

✅ *Başarı kriteri:* B1 kataloğunda 46 chapter, 441 iş; chapter dağılımı tabloyla aynı; basılan çıktı referansla aynı düzende; uygulamadaki yüzdeler elle sayılan değerlerle aynı.

**Faz 1 — Veri katmanı**

1. Tablolar, katalog yükleme, Logbook oluşturma.
2. Entry ekle / düzenle / sil; aktif/pasif kuralları (8.7'deki 6 kural).
3. Lookup kayıtları.

✅ *Başarı kriteri:* 8.7'deki her kural için birim testi geçiyor; bir işte iki aktif kayıt oluşturmak imkansız; 1.000 kayıtla yüzde sorguları <100 ms.

**Faz 2 — Onboarding ve iş ekleme**

1. Karşılama, form seçimi, ad soyad.
2. Chapter listesi, arama, iş listesi, kayıt formu.
3. “Aynı detaylarla devam et”, taslak saklama, aktif/pasif şeridi.

✅ *Başarı kriteri:* Onboarding <30 sn; ilk kayıt <60 sn, aynı vardiyadaki sonraki kayıtlar <20 sn; aramada “wheel” gibi bir kelimeyle ilgili iş ilk 3 sonuçta.

**Faz 3 — Fotoğraf, Kayıtlarım, İş detayı**

1. Fotoğraf ekleme, sıkıştırma, önizleme, silme.
2. Kayıtlarım listesi ve filtreler.
3. İş detayı ekranı, “Aktif yap”.

✅ *Başarı kriteri:* Bir foto <600 KB; aktif kaydı değiştirmek iki dokunuş; aktif kayıt silindiğinde doğru kayıt aktif oluyor.

**Faz 4 — İlerleme ekranları**

1. Genel yüzde, chapter çubukları, en eksik chapter'lar.

✅ *Başarı kriteri:* Yüzdeler, aynı kayıtlarla elle sayılan değerlerle birebir; pasif kayıt eklemek yüzdeyi değiştirmiyor.

**Faz 5 — Dışa aktarım, Ayarlar, yedekleme**

1. Defter ekranı, iki buton, paylaşım.
2. Ayarlar: kişisel bilgiler, defter değiştir, kayıtlı listeler, tema.
3. Yedek al / geri yükle.

✅ *Başarı kriteri:* Gerçek bir teknisyenin kayıtlarıyla üretilen defter, elle doldurulmuş defterle karşılaştırıldığında fark yok; pasif kayıtlar çıktıda yok; yedekten geri yükleme tüm kayıt ve fotoğrafları getiriyor.

**Faz 6 — Kapalı beta ve yayın**

1. 5–10 teknisyenle 2–3 hafta kapalı test (Play Console iç test kanalı).
2. Düzeltmeler, mağaza sayfası, SLOT'tan çapraz tanıtım.

✅ *Başarı kriteri:* Beta kullanıcılarının en az yarısı 2. haftada hâlâ kayıt giriyor; dışa aktarım kaynaklı hata bildirimi yok; kullanıcılar “hangi kayıt deftere yazılır?” sorusunu doğru cevaplıyor.

## 12. Kararlar, açık sorular ve sonraki adımlar

### Alınan kararlar (07.11.2026)

- Uygulamanın çalışma adı: **logbook**. Ücretsiz geliştirilecek; gelir modeli sonra.
- **Öncelik B1 ve B2.** Kullanıcı girişte birini seçer. Uçak tipi, motor tipi ve kuruma özel OJT listeleri (form tanımları) şimdilik yok; sonra detaylandırılacak.
- **Kendi boş Excel şablonumuzu** kuruyoruz; düzen ve B1 iş listesi taranmış B1.1 OJT formundan alındı. Kabul edilebilir resmi format bulununca güncellenecek.
- “Ortak işleri taşı” B1 ↔ B2 arası olacak; veri modeli hazır, buton sonra.
- Defterde bir işe bir kayıt. Uygulamada aynı işe birden fazla kayıt girilebilir; biri aktif, diğerleri pasif. Pasifler yüzdelere ve çıktılara girmez.
- Kayıt alanları: Date, Location, A/C Type, Registration, Maintenance Record Reference (isteğe bağlı), Supervisor. Trainee adı profilden.
- Listede olmayan işler “ek iş” olarak Additional Tasks bölümüne yazılır; yüzdeye girmez.
- Yüzde = aktif kaydı olan iş / toplam iş; sadece uygulamada gösterilir, Excel'e yazılmaz.
- Kapak, profil + eğitim bilgilerinden doldurulur; imzalar elle. Supervisor/assessor listeleri ve değerlendirme sayfası OJT dökümanına özel, B1/B2 defterinde yok.
- “Yapılan İşleri İndir” için **Yol B**: chapter başlıkları korunur, iş numaraları değişmez.
- İş arama ve task card fotoğrafı MVP'de.

### Hâlâ açık olanlar

1. **B2 iş listesi:** Bir B2 OJT formu örneği gerekiyor.
2. **Renkli metinler:** Taramada bazı iş açıklamalarındaki renkli kelimeler bir anlam taşıyor mu?

### Hemen sonraki adımlar

1. B1 iş listesini taramadan çıkarıp kontrol tablosu olarak sana vereyim; sen kontrol et.
2. Kendi Excel şablonumuzu kuralım ve sahte verilerle deneme çıktısı üretelim (Faz 0).
3. B2 OJT formu örneği bul.
4. Paralelde 3–5 teknisyene sor: Defterini nasıl dolduruyorsun? Ne kadar dolu? En çok neyi unutuyorsun?
