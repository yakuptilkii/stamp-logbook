import 'dart:io';
import 'dart:math' as math;
import 'package:image/image.dart' as img;

void main() {
  const masterPath = 'docs/brand/stamp_logo_master.png';
  final masterFile = File(masterPath);
  if (!masterFile.existsSync()) {
    stderr.writeln('Master logo not found at $masterPath');
    exitCode = 1;
    return;
  }

  final decoded = img.decodePng(masterFile.readAsBytesSync());
  if (decoded == null) {
    stderr.writeln('Failed to decode PNG at $masterPath');
    exitCode = 1;
    return;
  }

  // Sample 8x8 top-left corner patch to match the exact Canva background navy.
  var rSum = 0;
  var gSum = 0;
  var bSum = 0;
  const samplePatch = 8;
  for (var y = 0; y < samplePatch; y++) {
    for (var x = 0; x < samplePatch; x++) {
      final p = decoded.getPixel(x, y);
      rSum += p.r.toInt();
      gSum += p.g.toInt();
      bSum += p.b.toInt();
    }
  }
  const sampleCount = samplePatch * samplePatch;
  final bgR = (rSum / sampleCount).round();
  final bgG = (gSum / sampleCount).round();
  final bgB = (bSum / sampleCount).round();
  final hex =
      '#${bgR.toRadixString(16).padLeft(2, '0')}${bgG.toRadixString(16).padLeft(2, '0')}${bgB.toRadixString(16).padLeft(2, '0')}'
          .toUpperCase();

  stdout.writeln(
    'Loaded $masterPath (${decoded.width}x${decoded.height}), '
    'sampled bg=$hex '
    '(sRGB: ${(bgR / 255).toStringAsFixed(4)}, '
    '${(bgG / 255).toStringAsFixed(4)}, '
    '${(bgB / 255).toStringAsFixed(4)})',
  );

  // 1. Store export kit (Play Store 512x512 & App Store 1024x1024, opaque RGB)
  Directory('docs/brand').createSync(recursive: true);
  final store1024 = _composeOnSolidBg(
    decoded,
    size: 1024,
    contentScale: 0.94,
    bgR: bgR,
    bgG: bgG,
    bgB: bgB,
    opaqueRgb: true,
  );
  File('docs/brand/app_store_icon_1024.png')
      .writeAsBytesSync(img.encodePng(store1024));

  final store512 = _composeOnSolidBg(
    decoded,
    size: 512,
    contentScale: 0.94,
    bgR: bgR,
    bgG: bgG,
    bgB: bgB,
    opaqueRgb: true,
  );
  File('docs/brand/play_store_icon_512.png')
      .writeAsBytesSync(img.encodePng(store512));

  // 2. In-app Flutter logo asset (512x512 opaque PNG for crisp 3x rendering)
  Directory('assets/logo').createSync(recursive: true);
  final appLogo512 = _composeOnSolidBg(
    decoded,
    size: 512,
    contentScale: 0.96,
    bgR: bgR,
    bgG: bgG,
    bgB: bgB,
    opaqueRgb: true,
  );
  File('assets/logo/stamp_logo.png')
      .writeAsBytesSync(img.encodePng(appLogo512));

  // 3. iOS AppIcon.appiconset (15 sizes, full-bleed opaque RGB without alpha)
  const iosSizes = <String, int>{
    'Icon-App-20x20@1x.png': 20,
    'Icon-App-20x20@2x.png': 40,
    'Icon-App-20x20@3x.png': 60,
    'Icon-App-29x29@1x.png': 29,
    'Icon-App-29x29@2x.png': 58,
    'Icon-App-29x29@3x.png': 87,
    'Icon-App-40x40@1x.png': 40,
    'Icon-App-40x40@2x.png': 80,
    'Icon-App-40x40@3x.png': 120,
    'Icon-App-60x60@2x.png': 120,
    'Icon-App-60x60@3x.png': 180,
    'Icon-App-76x76@1x.png': 76,
    'Icon-App-76x76@2x.png': 152,
    'Icon-App-83.5x83.5@2x.png': 167,
    'Icon-App-1024x1024@1x.png': 1024,
  };
  final iosDir = Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset');
  iosDir.createSync(recursive: true);
  for (final entry in iosSizes.entries) {
    final targetSize = entry.value;
    final out = targetSize == 1024
        ? store1024
        : _composeOnSolidBg(
            decoded,
            size: targetSize,
            contentScale: 0.94,
            bgR: bgR,
            bgG: bgG,
            bgB: bgB,
            opaqueRgb: true,
          );
    File('${iosDir.path}/${entry.key}').writeAsBytesSync(img.encodePng(out));
  }

  // 4. iOS LaunchImage.imageset (1x, 2x, 3x matching LaunchScreen background)
  const iosLaunchSizes = <String, int>{
    'LaunchImage.png': 180,
    'LaunchImage@2x.png': 360,
    'LaunchImage@3x.png': 540,
  };
  final iosLaunchDir =
      Directory('ios/Runner/Assets.xcassets/LaunchImage.imageset');
  iosLaunchDir.createSync(recursive: true);
  for (final entry in iosLaunchSizes.entries) {
    final out = _composeOnSolidBg(
      decoded,
      size: entry.value,
      contentScale: 0.96,
      bgR: bgR,
      bgG: bgG,
      bgB: bgB,
      opaqueRgb: true,
    );
    File('${iosLaunchDir.path}/${entry.key}')
        .writeAsBytesSync(img.encodePng(out));
  }

  // 5. Android legacy icons (rounded square, 48..192 px)
  const androidLegacySizes = <String, int>{
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };
  for (final entry in androidLegacySizes.entries) {
    final dir = Directory('android/app/src/main/res/${entry.key}');
    dir.createSync(recursive: true);
    final out = _composeRoundedLegacy(
      decoded,
      size: entry.value,
      bgR: bgR,
      bgG: bgG,
      bgB: bgB,
    );
    File('${dir.path}/ic_launcher.png').writeAsBytesSync(img.encodePng(out));
  }

  // 6. Android adaptive foreground icons (seal safely inside 66% safe zone)
  const androidAdaptiveSizes = <String, int>{
    'mipmap-mdpi': 108,
    'mipmap-hdpi': 162,
    'mipmap-xhdpi': 216,
    'mipmap-xxhdpi': 324,
    'mipmap-xxxhdpi': 432,
  };
  for (final entry in androidAdaptiveSizes.entries) {
    final dir = Directory('android/app/src/main/res/${entry.key}');
    dir.createSync(recursive: true);
    final out = _composeAdaptiveForeground(
      decoded,
      size: entry.value,
      bgR: bgR,
      bgG: bgG,
      bgB: bgB,
    );
    File('${dir.path}/ic_launcher_foreground.png')
        .writeAsBytesSync(img.encodePng(out));
  }

  stdout.writeln(
    'Generated ${iosSizes.length} opaque iOS icons, '
    '${iosLaunchSizes.length} iOS launch images, '
    '${androidLegacySizes.length} Android legacy icons, '
    '${androidAdaptiveSizes.length} Android adaptive foreground icons, '
    'store icons (512 & 1024), and assets/logo/stamp_logo.png.',
  );
}

img.Image _composeOnSolidBg(
  img.Image src, {
  required int size,
  required double contentScale,
  required int bgR,
  required int bgG,
  required int bgB,
  required bool opaqueRgb,
}) {
  final canvas = img.Image(
    width: size,
    height: size,
    numChannels: opaqueRgb ? 3 : 4,
  );
  if (opaqueRgb) {
    img.fill(canvas, color: img.ColorRgb8(bgR, bgG, bgB));
  } else {
    img.fill(canvas, color: img.ColorRgba8(bgR, bgG, bgB, 255));
  }

  final innerSize = math.max(1, (size * contentScale).round());
  final resized = img.copyResize(
    src,
    width: innerSize,
    height: innerSize,
    interpolation: img.Interpolation.average,
  );
  final offset = ((size - innerSize) / 2).round();
  img.compositeImage(canvas, resized, dstX: offset, dstY: offset);
  return canvas;
}

img.Image _composeRoundedLegacy(
  img.Image src, {
  required int size,
  required int bgR,
  required int bgG,
  required int bgB,
}) {
  final base = _composeOnSolidBg(
    src,
    size: size,
    contentScale: 0.94,
    bgR: bgR,
    bgG: bgG,
    bgB: bgB,
    opaqueRgb: false,
  );
  final out = img.Image(width: size, height: size, numChannels: 4);
  final s = size.toDouble();
  final inset = s * 0.03;
  final radius = s * 0.22;

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final a = _roundedRectAlpha(
        x + 0.5,
        y + 0.5,
        inset,
        inset,
        s - inset,
        s - inset,
        radius,
      );
      if (a <= 0) continue;
      final p = base.getPixel(x, y);
      out.setPixelRgba(
        x,
        y,
        p.r.toInt(),
        p.g.toInt(),
        p.b.toInt(),
        (a * 255).round(),
      );
    }
  }
  return out;
}

img.Image _composeAdaptiveForeground(
  img.Image src, {
  required int size,
  required int bgR,
  required int bgG,
  required int bgB,
}) {
  // Fit seal at 68% inside the 108dp adaptive canvas (within 66-70% safe zone)
  // with a soft circular mask matching the exact adaptive background color.
  final full = _composeOnSolidBg(
    src,
    size: size,
    contentScale: 0.68,
    bgR: bgR,
    bgG: bgG,
    bgB: bgB,
    opaqueRgb: false,
  );
  final out = img.Image(width: size, height: size, numChannels: 4);
  final cx = size * 0.5;
  final cy = size * 0.5;
  final maskR = size * 0.36;

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final dx = (x + 0.5) - cx;
      final dy = (y + 0.5) - cy;
      final dist = math.sqrt(dx * dx + dy * dy);
      final alpha = (maskR + 0.75 - dist).clamp(0.0, 1.0);
      if (alpha <= 0) continue;
      final p = full.getPixel(x, y);
      out.setPixelRgba(
        x,
        y,
        p.r.toInt(),
        p.g.toInt(),
        p.b.toInt(),
        (alpha * 255).round(),
      );
    }
  }
  return out;
}

double _roundedRectAlpha(
  double px,
  double py,
  double left,
  double top,
  double right,
  double bottom,
  double radius,
) {
  final cx = (left + right) * 0.5;
  final cy = (top + bottom) * 0.5;
  final hx = (right - left) * 0.5 - radius;
  final hy = (bottom - top) * 0.5 - radius;
  final dx = (px - cx).abs() - hx;
  final dy = (py - cy).abs() - hy;
  final ox = math.max(dx, 0.0);
  final oy = math.max(dy, 0.0);
  final d = math.sqrt(ox * ox + oy * oy) + math.min(math.max(dx, dy), 0.0) - radius;
  return (0.5 - d).clamp(0.0, 1.0);
}
