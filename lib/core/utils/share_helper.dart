import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

/// Computes a safe non-zero popover anchor rect for iPadOS UIActivityViewController.
Rect computeShareOrigin(BuildContext context) {
  try {
    final renderObject = context.findRenderObject();
    if (renderObject is RenderBox &&
        renderObject.hasSize &&
        renderObject.size.width > 0 &&
        renderObject.size.height > 0) {
      final offset = renderObject.localToGlobal(Offset.zero);
      return offset & renderObject.size;
    }
    final size = MediaQuery.maybeSizeOf(context);
    if (size != null && size.width > 0 && size.height > 0) {
      return Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: 40,
        height: 40,
      );
    }
  } catch (_) {}
  return const Rect.fromLTWH(0, 0, 1, 1);
}

/// Shares files or text via [SharePlus] with an explicit [sharePositionOrigin]
/// so iPadOS never throws an UIPopoverPresentationController exception.
Future<ShareResult> shareSafely({
  Rect? sharePositionOrigin,
  BuildContext? context,
  List<XFile>? files,
  String? text,
  String? title,
}) {
  final origin = sharePositionOrigin ??
      (context != null ? computeShareOrigin(context) : const Rect.fromLTWH(0, 0, 1, 1));
  return SharePlus.instance.share(
    ShareParams(
      files: files,
      text: text,
      title: title,
      sharePositionOrigin: origin,
    ),
  );
}
