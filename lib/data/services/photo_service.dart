import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PhotoCompressionResult {
  final String savedPath;
  final int sizeInBytes;

  const PhotoCompressionResult({
    required this.savedPath,
    required this.sizeInBytes,
  });
}

class PhotoService {
  final ImagePicker _picker = ImagePicker();
  final String? customBaseDir;

  PhotoService({this.customBaseDir});

  Future<Directory> _getPhotosDirectory() async {
    final String basePath;
    if (customBaseDir != null) {
      basePath = customBaseDir!;
    } else {
      final docDir = await getApplicationDocumentsDirectory();
      basePath = docDir.path;
    }
    final photosDir = Directory(p.join(basePath, 'task_card_photos'));
    if (!photosDir.existsSync()) {
      photosDir.createSync(recursive: true);
    }
    return photosDir;
  }

  static String _resolveSafeFileName(String? customFileName) {
    if (customFileName == null) {
      return 'tc_${DateTime.now().microsecondsSinceEpoch}.jpg';
    }
    final base = p.basename(customFileName).trim();
    if (base.isEmpty || base == '.' || base == '..' || base.contains('\x00')) {
      throw ArgumentError.value(customFileName, 'customFileName', 'Invalid file name');
    }
    return base;
  }

  Future<String?> pickAndSavePhoto({required bool fromCamera}) async {
    final XFile? picked = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    final res = await compressAndSaveBytes(bytes);
    return res.savedPath;
  }

  /// Tarama (OCR) için görsel seçer ve orijinal dosya yolunu döndürür.
  /// - Kamerada (Faz 4, Android): kenar bulma & perspektif düzeltmeli ML Kit Belge
  ///   Tarayıcı (`DocumentScanner`) kullanılır; iOS veya desteklenmeyen cihazlarda
  ///   standart kameraya düşülür.
  /// - Galeride: küçültme olmadan orijinal dosya döndürülür (EXIF yönü OCR
  ///   sırasında uygulanır).
  Future<String?> pickOriginalImagePath({
    required bool fromCamera,
    bool useDocumentScannerForCamera = true,
  }) async {
    if (Platform.isAndroid && fromCamera && useDocumentScannerForCamera) {
      final scanner = DocumentScanner(
        options: DocumentScannerOptions(
          documentFormats: const {DocumentFormat.jpeg},
          pageLimit: 1,
          mode: ScannerMode.full,
          isGalleryImport: false,
        ),
      );
      try {
        final result = await scanner.scanDocument();
        final images = result.images ?? const <String>[];
        if (images.isEmpty) return null;
        return images.first;
      } on PlatformException catch (e) {
        final msg = (e.message ?? '').toLowerCase();
        if (msg.contains('cancel')) {
          return null;
        }
        debugPrint(
          '[STAMP-OCR] Belge tarayıcı başlatılamadı (${e.message}), kameraya düşülüyor.',
        );
      } on MissingPluginException {
        debugPrint(
          '[STAMP-OCR] Belge tarayıcı eklentisi yok, kameraya düşülüyor.',
        );
      } finally {
        try {
          await scanner.close();
        } catch (_) {}
      }
    }

    final XFile? picked = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      requestFullMetadata: false,
    );
    return picked?.path;
  }

  /// Var olan bir görsel dosyasını sıkıştırıp uygulama klasörüne kopyalar.
  Future<String?> compressAndSaveFile(String sourcePath) async {
    final file = File(sourcePath);
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();
    final res = await compressAndSaveBytes(bytes);
    return res.savedPath;
  }

  Future<String> compressAndSavePhoto(String sourcePath) async {
    final saved = await compressAndSaveFile(sourcePath);
    return saved ?? sourcePath;
  }

  /// Önceden sıkıştırılmış JPEG baytlarını çift sıkıştırma yapmadan
  /// doğrudan `task_card_photos` klasörüne kaydeder.
  Future<PhotoCompressionResult> savePrecompressedBytes(
    Uint8List jpegBytes, {
    String? customFileName,
  }) async {
    final dir = await _getPhotosDirectory();
    final canonDir = p.canonicalize(dir.path);
    final fileName = _resolveSafeFileName(customFileName);
    final targetPath = p.canonicalize(p.join(canonDir, fileName));
    if (!p.isWithin(canonDir, targetPath)) {
      throw ArgumentError.value(customFileName, 'customFileName', 'Path traversal rejected');
    }
    final file = File(targetPath);
    await file.writeAsBytes(jpegBytes, flush: true);

    return PhotoCompressionResult(
      savedPath: targetPath,
      sizeInBytes: jpegBytes.length,
    );
  }

  /// Section 8.8 rule:
  /// "Kaydetmeden önce sıkıştırılır: uzun kenar en fazla 1600 px, JPEG kalite ~%80 (foto başına ~300–500 KB)."
  Future<PhotoCompressionResult> compressAndSaveBytes(
    Uint8List rawBytes, {
    String? customFileName,
  }) async {
    final outputBytes = await Isolate.run(() {
      final decoded = img.decodeImage(rawBytes);
      if (decoded == null) {
        return rawBytes;
      }
      // EXIF yön bilgisini piksellere uygula (yan çekilmiş fotoğraflar).
      var processed = img.bakeOrientation(decoded);
      final width = processed.width;
      final height = processed.height;
      if (width > 1600 || height > 1600) {
        if (width >= height) {
          processed = img.copyResize(processed, width: 1600);
        } else {
          processed = img.copyResize(processed, height: 1600);
        }
      }
      return Uint8List.fromList(img.encodeJpg(processed, quality: 80));
    });

    return savePrecompressedBytes(outputBytes, customFileName: customFileName);
  }

  Future<void> deletePhotoFile(String path) async {
    try {
      if (path.trim().isEmpty) return;
      final photosDir = await _getPhotosDirectory();
      final canonDir = p.canonicalize(photosDir.path);
      final canonTarget = p.canonicalize(path);
      if (!p.isWithin(canonDir, canonTarget)) {
        return;
      }
      final file = File(canonTarget);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore file deletion errors
    }
  }

  Future<Directory> getPhotosDir() => _getPhotosDirectory();
}
