import 'dart:io';
import 'package:flutter/material.dart';
import '../../domain/models/catalog_models.dart';
import 'app_theme.dart';

/// Visual STAMP seal logo widget adaptable to light, dark, and AppBar surfaces.
/// Uses the official STAMP circular seal asset (`assets/logo/stamp_logo.png`).
class StampLogoWidget extends StatelessWidget {
  final double height;
  final bool compact;
  final bool? onDarkSurface;

  const StampLogoWidget({
    super.key,
    this.height = 56,
    this.compact = false,
    this.onDarkSurface,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useLightText = onDarkSurface ?? (compact || isDark);
    final primaryColor = useLightText
        ? const Color(0xFF38BDF8)
        : AppTheme.primaryBlue;
    final textColor = useLightText ? Colors.white : const Color(0xFF0F172A);
    final subColor = useLightText
        ? const Color(0xFF94A3B8)
        : const Color(0xFF475569);

    final badgeSize = compact ? height : height * 0.96;
    final borderRadius = BorderRadius.circular(badgeSize * 0.24);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
              width: compact ? 1.2 : 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryBlue.withValues(alpha: 0.20),
                blurRadius: compact ? 4 : 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular((badgeSize * 0.24) - 1),
            child: Image.asset(
              'assets/logo/stamp_logo.png',
              width: badgeSize,
              height: badgeSize,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFF0F172A),
                alignment: Alignment.center,
                child: Icon(
                  Icons.verified_outlined,
                  color: const Color(0xFF38BDF8),
                  size: badgeSize * 0.56,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: compact ? 10 : 14),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'STAMP',
              style: TextStyle(
                color: textColor,
                fontSize: compact ? height * 0.50 : height * 0.46,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.8,
                height: 1.05,
              ),
            ),
            if (!compact)
              Text(
                'LOGBOOK TRACKER',
                style: TextStyle(
                  color: primaryColor.withValues(alpha: 0.92),
                  fontSize: height * 0.16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              )
            else
              Text(
                'LOGBOOK TRACKER',
                style: TextStyle(
                  color: subColor,
                  fontSize: height * 0.19,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Section 8.1 Rule 4:
/// "Her an nerede olduğunu bil. Üst çubukta her zaman seçili defter rozeti (B1 / B2) görünür."
class LogbookBadge extends StatelessWidget {
  final String catalogCode;

  const LogbookBadge({super.key, required this.catalogCode});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF0284C7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        catalogCode,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 13,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Coming soon badge ("Yakında" / "Coming soon")
class ComingSoonBadge extends StatelessWidget {
  final String label;

  const ComingSoonBadge({super.key, this.label = 'Yakında'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.amber.shade700),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.amber.shade800,
          fontWeight: FontWeight.w800,
          fontSize: 11.5,
        ),
      ),
    );
  }
}

/// Incomplete badge ("Eksik" / "Incomplete") for Experience items missing recommended fields.
class IncompleteBadge extends StatelessWidget {
  final String label;

  const IncompleteBadge({super.key, this.label = 'Eksik'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.amber.shade700),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.amber.shade900,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Logbook source badge ("Logbook") for Experience items synced from Logbook.
class LogbookSourceBadge extends StatelessWidget {
  final String label;

  const LogbookSourceBadge({super.key, this.label = 'Logbook'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppTheme.primaryBlue.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.primaryBlue,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Section 8.1 color & label system:
/// - İş tipi: Renkli küçük çip: Inspection, R/I, Servicing, Test, Troubleshooting
class TaskTypeChip extends StatelessWidget {
  final TaskType taskType;

  const TaskTypeChip({super.key, required this.taskType});

  @override
  Widget build(BuildContext context) {
    if (taskType == TaskType.none || taskType.label.isEmpty) {
      return const SizedBox.shrink();
    }
    final color = AppTheme.taskTypeColor(taskType);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        taskType.label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Section 8.1 color & label system:
/// - Aktif kayıt: Yeşil nokta + "Aktif"
/// - Pasif kayıt: Gri, soluk + "Pasif"
/// - Ek iş: "Ek"
class EntryStatusBadge extends StatelessWidget {
  final bool isActive;
  final bool isExtraTask;
  final bool detailedLabel;

  const EntryStatusBadge({
    super.key,
    required this.isActive,
    this.isExtraTask = false,
    this.detailedLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isExtraTask) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFF7C3AED).withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.45),
          ),
        ),
        child: const Text(
          'Ek',
          style: TextStyle(
            color: Color(0xFF7C3AED),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    if (isActive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.activeGreen.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: AppTheme.activeGreen.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppTheme.activeGreen,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              detailedLabel ? 'Aktif – deftere yazılacak' : 'Aktif',
              style: const TextStyle(
                color: AppTheme.activeGreen,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
      ),
      child: const Text(
        'Pasif',
        style: TextStyle(
          color: Colors.grey,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Section 8.1 color & label system:
/// - Yapılmamış iş: Gri boş daire
/// - Yapılmış iş: Yeşil ✓
class TaskCompletionIndicator extends StatelessWidget {
  final bool isCompleted;

  const TaskCompletionIndicator({super.key, required this.isCompleted});

  @override
  Widget build(BuildContext context) {
    if (isCompleted) {
      return Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(
          color: AppTheme.activeGreen,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 18,
        ),
      );
    }

    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.grey.shade400,
          width: 2,
        ),
      ),
    );
  }
}

/// Full-screen zoomable photo viewer with optional delete and "Item'a git" buttons.
class FullScreenPhotoViewer extends StatelessWidget {
  final String filePath;
  final VoidCallback? onDelete;
  final VoidCallback? onGoToItem;
  final String? goToItemLabel;

  const FullScreenPhotoViewer({
    super.key,
    required this.filePath,
    this.onDelete,
    this.onGoToItem,
    this.goToItemLabel,
  });

  @override
  Widget build(BuildContext context) {
    final file = File(filePath);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Task Card Fotoğrafı'),
        actions: [
          if (onGoToItem != null)
            TextButton.icon(
              key: const Key('photo_viewer_go_to_item_btn'),
              onPressed: () {
                Navigator.of(context).pop();
                onGoToItem!();
              },
              icon: const Icon(Icons.open_in_new_rounded, color: Colors.white),
              label: Text(
                goToItemLabel ?? 'Item\'a git',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              tooltip: 'Fotoğrafı Sil',
              onPressed: () {
                Navigator.of(context).pop();
                onDelete!();
              },
            ),
        ],
      ),
      body: Center(
        child: file.existsSync()
            ? InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.5,
                child: Image.file(
                  file,
                  fit: BoxFit.contain,
                  cacheWidth: 1600,
                  errorBuilder: (_, _, _) => const Text(
                    'Fotoğraf dosyası yüklenemedi.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            : const Text(
                'Fotoğraf dosyası bulunamadı.',
                style: TextStyle(color: Colors.white70),
              ),
      ),
    );
  }
}

/// Manages [TextEditingController] instances inside a dialog or bottom sheet
/// and disposes them cleanly in [State.dispose] after the route exit animation.
class DialogControllersScope extends StatefulWidget {
  final int count;
  final List<String> initialTexts;
  final Widget Function(
    BuildContext context,
    List<TextEditingController> controllers,
  ) builder;

  const DialogControllersScope({
    super.key,
    this.count = 1,
    this.initialTexts = const [],
    required this.builder,
  });

  @override
  State<DialogControllersScope> createState() => _DialogControllersScopeState();
}

class _DialogControllersScopeState extends State<DialogControllersScope> {
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      widget.count,
      (i) => TextEditingController(
        text: i < widget.initialTexts.length ? widget.initialTexts[i] : '',
      ),
    );
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controllers);
}
