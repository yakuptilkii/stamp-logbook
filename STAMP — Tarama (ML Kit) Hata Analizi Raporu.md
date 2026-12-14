# STAMP — Tarama (ML Kit) Hata Analizi Raporu

Nov 12, 2026 · @Yakup

## Özet

Tarama, test kitindeki 15 görselin hiçbirinden veri çıkarmıyor. En temiz daktilo belgelerde de durum aynı, bu yüzden sorun görsel kalitesi değil. Sorun, görselin seçildiği an ile formun dolduğu an arasındaki zincirde. Bu zincirde 6 halka var; kopukluk bunlardan birinde.

Belirti, ML Kit'in çalışmadığını düşündürüyor ama henüz kanıtlamıyor. ML Kit metni okuyup, bu metin sonradan da kayboluyor olabilir: ayıklayıcıda bir hata ya da form alanlarına aktarım sırasında. İki durumu ayırmanın tek yolu, ML Kit'in döndürdüğü ham metni ekranda görmek.

En olası 3 neden:

1. **Hata sessizce yutuluyor.** Zincirin herhangi bir yerinde fırlatılan hata bir `try/catch` tarafından yakalanıp boş sonuç olarak dönüyor. Bu başlı başına bir neden değil, ama diğer bütün nedenleri "veri yok" belirtisine dönüştüren mekanizma.
2. **ML Kit'e geçerli bir görsel ulaşmıyor.** Örneğin dosya yolu `file://` önekiyle veriliyor ya da JPEG baytları `InputImage.fromBytes` ile gönderiliyor. Android'de `fromBytes` sadece ham `nv21` piksel verisi kabul ediyor.
3. **ML Kit okuyor ama sonuç forma ulaşmıyor.** Ayıklayıcı boş değer üzerinde çöküyor ya da form alanları `initialValue` ile kurulmuş. `initialValue` sonradan gelen değeri göstermez.

**İlk yapılacak iş:** her halkanın çıktısını loglayan bir ham OCR ekranı (Bölüm 6). Bu ekran ilk denemede sorunun hangi halkada olduğunu gösterir; geri kalan teşhis buna göre yürür.

## Belirti ve test sonuçları

Test kitindeki görsellerin hepsinde STAMP sıfır alan doldurdu. Aynı görsellerde bilgisayardaki basit bir OCR (Tesseract) beklenen alanların çoğunu metin olarak buldu.

| Grup | Görseller | Tesseract: metinde bulunan alan (7 üzerinden) | STAMP: doldurulan alan |
| --- | --- | --- | --- |
| Basılı / daktilo | ATL-01, TC-01…TC-04 | 5–6 | 0 |
| El yazısı taklidi | ATL-02, ATL-03, ATL-05 | 3–4 | 0 |
| Kötü çekim | K1…K6 | 0–4 | 0 |
| Gerçek ATL fotoğrafı | ATL 4416 | 3 | 0 |

Tesseract burada sadece kaba bir ölçü; telefondaki ML Kit genelde ondan iyi okur.

**Bu sonuç neyi kanıtlıyor:**

- Sorun görsel kalitesi değil. Temiz basılı bir task card'dan sıfır alan çıkması, okuma zorluğuyla açıklanamaz.
- Sorun sistematik. Her görselde aynı sonuç geliyor; bu, bir adımın her seferinde aynı şekilde koptuğunu gösterir.

**Neyi kanıtlamıyor:**

- ML Kit'in metin döndürmediğini. Uygulama şu an ham metni göstermiyor. ML Kit'in metin döndürüp sonraki adımların onu kaybetmesi aynı belirtiyi verir.
- Sorunun ML Kit kütüphanesinin kendisinde olduğunu. Google'ın modeli telefonda yaygın olarak çalışıyor. Hatanın uygulamanın onu nasıl çağırdığında olma ihtimali çok daha yüksek.

## Tarama boru hattı

Bir görselin form alanına dönüşmesi 6 halkalı bir zincir. ML Kit bunlardan sadece biri (4. halka); kopukluk diğer beşinde de olabilir.

&#91;embedded content: tarama boru hattı · 6 halka, kırılma noktaları\]

Ham metin ekranı, zinciri ML Kit'in hemen arkasından ikiye böler. Teşhisin ilk adımının bu olmasının nedeni bu.

## Olası sebepler

Sebepler, "her görselde sıfır veri" belirtisini açıklama gücüne göre sıralı. İlk altısı bu belirtiyi tek başına açıklayabilir, 7–10 belirli kod yapılarında açıklayabilir. Son ikisi tek başına açıklayamaz ama düzeltilmezse sonucu bozar. Kontrol ettikçe Durum sütununu güncelle.

| # | Halka | Olası sebep | Belirtiye uyum | Nasıl doğrulanır | Çözüm | Durum |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Tümü | Hata `try/catch` içinde yutuluyor, ekrana boş sonuç dönüyor | Yüksek. Diğer tüm sebepleri "veri yok"a çevirir | Her `catch` bloğuna `debugPrint('$e\n$st')` ekle, `adb logcat` ile izle | Hatayı logla, kullanıcıya "Tarama başarısız" + kısa kod göster | Kontrol edilmedi |
| 2 | InputImage | JPEG/PNG dosya baytları `InputImage.fromBytes` ile veriliyor | Yüksek. Android'de `fromBytes` sadece ham `nv21` kabul eder | Kodda `fromBytes` ara | Dosyadan gelen görsel için `InputImage.fromFilePath(path)` | Kontrol edilmedi |
| 3 | Dosya yolu | Yol `file://` önekli URI olarak veriliyor ya da yanlış dosyaya işaret ediyor | Yüksek. Belge tarayıcının döndürdüğü yol için tipik | Yolu logla; `File(path).existsSync()` ve dosya boyutunu yazdır | `Uri.parse(p).toFilePath()` ile düz yola çevir | Kontrol edilmedi |
| 4 | Ayıklayıcı | `match!.group(1)` gibi null-kontrolsüz kod, ilk bulunamayan alanda çöküyor | Yüksek. Her belgede en az bir etiket eksik olur, sonuç hep sıfır | Ham metni ayıklayıcıya elle ver (birim test) | Her alanı bağımsız ve null-güvenli çıkar; bulunamayan alan sadece boş kalsın | Kontrol edilmedi |
| 5 | Forma aktarım | Form alanları `TextFormField(initialValue: …)` ile kurulmuş; sonradan gelen değeri göstermez | Yüksek. Veri var ama ekran boş görünür | Ayıklayıcı sonucunu logla; dolu ama ekran boşsa sorun burada | `TextEditingController.text = değer` + `setState` | Kontrol edilmedi |
| 6 | ML Kit çağrısı | Platform kurulumu eksik: iOS'ta 1.0.x sürümünde `LatinOCRResources.bundle` Runner'a eklenmemiş, ya da eklenti sürümleri uyumsuz | iOS'ta yüksek, Android'de düşük. Android'de Latin modeli uygulamaya gömülü gelir | Hangi platform? `pubspec.lock` içinde `google_mlkit_*` sürümleri aynı ailede mi? | Kurulum adımlarını tamamla; tek tek paketler ya da şemsiye paket, ikisi birden değil | Kontrol edilmedi |
| 7 | ML Kit çağrısı | `TextRecognizer.close()` işlem bitmeden çağrılıyor ya da kapatılmış nesne yeniden kullanılıyor | Orta | `processImage` öncesi ve sonrası log | `try { await r.processImage(img); } finally { await r.close(); }` | Kontrol edilmedi |
| 8 | ML Kit çağrısı | ML Kit `compute` / `Isolate.run` içinde çağrılıyor; eklenti platform kanalı kullanır, arka plan isolate'te ek kurulum olmadan çalışmaz | Orta. Performans için isolate kullanıldıysa yüksek | Kodda `compute` ve `Isolate` ara | ML Kit'i ana isolate'te çağır; sadece ayıklayıcıyı isolate'e taşı | Kontrol edilmedi |
| 9 | Dosya yolu | Görsel uygulama klasörüne kopyalanırken kopyalama `await` edilmeden OCR başlıyor ya da geçici dosya siliniyor | Orta | OCR anında dosya boyutunu logla (0 bayt mı?) | Kopyalamayı bekle, kopyanın yolunu kullan | Kontrol edilmedi |
| 10 | Ayıklayıcı | Kurallar tek etiket biçimi bekliyor (ör. sadece `A/C REG`); ML Kit etiket ile değeri farklı satırlarda döndürebilir | Orta. Tek başına her alanı sıfırlamaz | Ham metinde etiket ve değer aynı satırda mı bak | Etiket eş anlamlıları + satır/blok komşuluğu ile arama (ATL profili) | Kontrol edilmedi |
| 11 | Görsel alma | `image_picker` `maxWidth` / `imageQuality` ile görseli küçültüyor; ML Kit karakter başına en az 16×16 px ister | Düşük. Okumayı zayıflatır, tek başına sıfırlamaz | OCR'a giden görselin piksel boyutunu logla | Belgelerde küçültmeyi kaldır; A4 için en az \~1600 px genişlik | Kontrol edilmedi |
| 12 | Görsel alma | Telefonun kaydettiği EXIF yön bilgisi uygulanmıyor | Düşük. Sadece yan çekilmiş görselleri etkiler (test kitinde K1) | K1 ile düz hâlini karşılaştır | Görseli EXIF'e göre döndürüp kaydet, sonra OCR'a ver | Kontrol edilmedi |

Belge tarayıcı (`google_mlkit_document_scanner`) sadece Android'de çalışır. Arayüzü ve modelleri Google Play Hizmetleri üzerinden gelir. Tarayıcı bir hata verirse bu genelde tarayıcı ekranında görünür, "veri yok" olarak değil. Bu yüzden listeye ayrı satır olarak alınmadı.

## Teşhis planı

Adımlar sırayla yapılır; her adım bir sonrakinin nereye bakacağını belirler. Tüm testlerde aynı görsel kullanılmalı: `02_task_card/TC-01_stilA.jpg`. En temiz belge bu; okunması gereken değerler belli (TC-DMA, A320, IST, WO-260311, 11.11.26, DMO 4117).

1. **Hataları görünür yap.** Tarama zincirindeki her `catch` bloğuna hata ve stack trace logu ekle. Telefonu USB ile bağla, `adb logcat` (ya da `flutter logs`) açıkken TC-01'i tara.
   - Başarı kriteri: logda ya bir hata satırı ya da "OCR tamam" satırı görünüyor. Hiçbir satır görünmüyorsa tarama kodu hiç çalışmıyor demektir (butonun bağlantısını kontrol et).
2. **Ham OCR ekranını ekle (Bölüm 6) ve TC-01'i tara.** Sonuç üç yoldan birine düşer:
   - Ham metin dolu → ML Kit çalışıyor. Sorun ayıklayıcıda ya da forma aktarımda. Adım 4'e geç.
   - Ham metin boş, hata yok → görsel ML Kit'e boş ya da yanlış ulaşıyor. Adım 3'e geç.
   - Hata var → hata türü sebebi gösterir. `MissingPluginException`: sıra 6. Dosya bulunamadı / `IOException`: sıra 3 veya 9. Kapatılmış nesne hatası: sıra 7. Arka plan isolate / binary messenger hatası: sıra 8.
   - Başarı kriteri: hangi yolda olduğun kesin.
3. **ML Kit'e giden girdiyi kontrol et.** OCR'dan hemen önce yolu, dosyanın var olup olmadığını, bayt boyutunu ve piksel boyutunu logla. `InputImage` nasıl kuruluyor, ona bak.
   - Başarı kriteri: dosya var, boyutu 100 KB'tan büyük, genişliği en az 1600 px, `InputImage.fromFilePath` kullanılıyor ve ham metin artık dolu geliyor.
4. **Ayıklayıcıyı tek başına test et.** Adım 2'deki ham metni kopyala, bir birim teste koy, ayıklayıcıyı bu metinle çalıştır.
   - Başarı kriteri: istisna yok ve TC-01 için tescil, tip, istasyon, referans ve tarihten en az 4'ü dolu.
5. **Forma aktarımı kontrol et.** Ayıklayıcının döndürdüğü sonucu logla ve ekrandaki form alanlarıyla karşılaştır.
   - Başarı kriteri: logdaki her değer ekrandaki ilgili alanda görünüyor.
6. **Tüm test kitiyle tekrar dene.** 15 görseli tara, sonuçları `ground_truth.json` ile karşılaştır.
   - Başarı kriteri: basılı belgelerde (ATL-01, TC-01…TC-03) tescil, tip, istasyon, referans ve tarih %90 ve üzeri doğru. ATL-04 ve TC-04'te sıfır uydurma değer. K1 (yan dönmüş) düz hâliyle aynı sonucu veriyor.

## Teşhis kodu

Aşağıdaki kod uygulamanın kendi tarama akışını kullanmaz; ML Kit'i doğrudan ve doğru şekilde çağırır. Bu kodla ham metin geliyor ama uygulamanın kendi akışında gelmiyorsa ML Kit sağlamdır; fark uygulamanın akışındadır. Bu kodla da boş geliyorsa sorun kurulumdadır (sıra 6).

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrDebugResult {
  final List<String> log = [];
  String rawText = '';
}

Future<OcrDebugResult> runOcrDebug(String inputPath) async {
  final r = OcrDebugResult();
  void step(String s) {
    r.log.add(s);
    debugPrint('[STAMP-OCR] $s');
  }

  // Halka 2: dosya yolu
  final path = inputPath.startsWith('file://')
      ? Uri.parse(inputPath).toFilePath()
      : inputPath;
  step('gelen yol: $inputPath');
  step('kullanılan yol: $path');
  final file = File(path);
  if (!file.existsSync()) {
    step('HATA: dosya yok');
    return r;
  }
  final bytes = await file.readAsBytes();
  final img = await decodeImageFromList(bytes);
  step('boyut: ${bytes.length ~/ 1024} KB, ${img.width}x${img.height} px');

  // Halka 3-4: InputImage + ML Kit
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final input = InputImage.fromFilePath(path);
    final sw = Stopwatch()..start();
    final text = await recognizer.processImage(input);
    step('OCR tamam: ${text.blocks.length} blok, '
        '${text.text.length} karakter, ${sw.elapsedMilliseconds} ms');
    r.rawText = text.text;
  } catch (e, st) {
    step('HATA (${e.runtimeType}): $e');
    debugPrint('$st');
  } finally {
    await recognizer.close();
  }
  return r;
}

class OcrDebugScreen extends StatefulWidget {
  final String imagePath;
  const OcrDebugScreen({super.key, required this.imagePath});
  @override
  State<OcrDebugScreen> createState() => _OcrDebugScreenState();
}

class _OcrDebugScreenState extends State<OcrDebugScreen> {
  OcrDebugResult? result;

  @override
  void initState() {
    super.initState();
    runOcrDebug(widget.imagePath).then((r) {
      if (mounted) setState(() => result = r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return Scaffold(
      appBar: AppBar(title: const Text('OCR hata ayıklama')),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              ...r.log.map((l) =>
                  Text(l, style: const TextStyle(fontFamily: 'monospace'))),
              const Divider(),
              SelectableText(
                  r.rawText.isEmpty ? '(ham metin boş)' : r.rawText),
            ]),
    );
  }
}
```

Bu ekranı Ayarlar'da gizli bir menüye ya da sadece `kDebugMode` iken görünen bir butona bağla. Tarama ekranındaki aynı görsel yolunu ona ver.

Uygulamanın kendi akışına da aynı `[STAMP-OCR]` önekiyle şu 5 log noktasını ekle:

1. Görsel seçildiğinde: dönen yol (tarayıcıdan mı, galeriden mi).
2. `InputImage` kurulmadan hemen önce: kullanılan yol ve hangi constructor.
3. `processImage` sonrası: blok ve karakter sayısı.
4. Ayıklayıcı sonrası: çıkan alanların tamamı (`toJson()`).
5. Form doldurulduktan sonra: controller'lardaki değerler.

Logda ilk boş ya da hatalı görünen satır, kopuk halkayı gösterir.

## Sonraki adımlar

Teşhis planının 2. adımından sonra logları ve ham metin ekranının görüntüsünü paylaşırsan, sebebi kesinleştirip düzeltmeyi birlikte yazabiliriz.

- [ ] Telefon Android mi, iPhone mu? (Sıra 6 buna göre önem kazanır.)
- [ ] `pubspec.lock` içindeki `google_mlkit_*` paket sürümleri
- [ ] Tarama akışının kodu: görsel seçimi, `InputImage` kurulumu, ayıklayıcı ve form doldurma
- [ ] Teşhis ekranında TC-01 için çıkan log ve ham metin

Bu düzeltme sadece basılı alanları geri getirir. El yazılı ATL alanları (corrective action, AMM numarası, tarih, saat) düzgün çalışan bir ML Kit ile de güvenilir okunmaz. Bunlar için görselin kendisi, kullanıcı onayıyla bulut bir görsel modele gönderilmeli. Bu ayrı bir iş ve Güncelleme Raporu 1'in tarama bölümüne eklenecek.

## Kaynaklar

- [google\_mlkit\_text\_recognition — pub.dev](https://pub.dev/packages/google_mlkit_text_recognition): platform gereksinimleri, iOS kaynak paketi, gömülü Latin modeli
- [google\_mlkit\_commons — pub.dev](https://pub.dev/packages/google_mlkit_commons): `InputImage` constructor'ları, `fromBytes` format kısıtı (Android'de sadece `nv21`)
- [Eklentinin Android build.gradle dosyası — GitHub](https://github.com/flutter-ml/google_ml_kit_flutter/blob/master/packages/google_mlkit_text_recognition/android/build.gradle): Android'de gömülü `com.google.mlkit:text-recognition:16.0.1`
- [ML Kit Text Recognition v2, Android — Google](https://developers.google.com/ml-kit/vision/text-recognition/v2/android): karakter başına en az 16×16 px, belge için \~720×1280 px, indirilmemiş modelde boş sonuç
- [google\_mlkit\_document\_scanner — pub.dev](https://pub.dev/packages/google_mlkit_document_scanner): sadece Android, Play Hizmetleri üzerinden çalışır
