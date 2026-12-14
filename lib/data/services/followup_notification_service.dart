import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../domain/models/followup_models.dart';

typedef FollowUpNotificationActionCallback = Future<void> Function(
  String noteId,
  String actionId,
);

class FollowUpNotificationService {
  static const String actionResolved = 'action_resolved';
  static const String actionSnooze3Days = 'action_snooze_3d';
  static const String actionOpen = 'action_open';
  static const String channelId = 'stamp_followup_reminders';
  static const String channelName = 'Follow-Up Hatırlatıcıları';

  final FlutterLocalNotificationsPlugin _plugin;
  final bool testMode;
  bool _initialized = false;
  FollowUpNotificationActionCallback? onActionReceived;

  /// Testlerde zamanlanan bildirimleri doğrulamak için bellek içi kayıt (noteId -> detay).
  final Map<String, ({String noteId, DateTime scheduledDate, String title, String body})>
      scheduledForTest = {};

  FollowUpNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    this.testMode = false,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static int notificationIdForNote(String noteId) {
    return noteId.hashCode & 0x7FFFFFFF;
  }

  Future<void> initialize({
    FollowUpNotificationActionCallback? onActionReceived,
    FollowUpNotificationActionCallback? onAction,
  }) async {
    if (onActionReceived != null) {
      this.onActionReceived = onActionReceived;
    } else if (onAction != null) {
      this.onActionReceived = onAction;
    }
    if (_initialized) return;
    if (testMode) {
      _initialized = true;
      return;
    }
    try {
      tz_data.initializeTimeZones();
      _configureLocalTimeZone();
    } catch (_) {}

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings();
      const linuxSettings = LinuxInitializationSettings(
        defaultActionName: 'Open notification',
      );
      const windowsSettings = WindowsInitializationSettings(
        appName: 'STAMP',
        appUserModelId: 'app.stamplogbook',
        guid: '6c960278-7d0a-49af-9412-4fb1431bef1b',
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
          macOS: darwinSettings,
          linux: linuxSettings,
          windows: windowsSettings,
        ),
        onDidReceiveNotificationResponse: (response) async {
          final payload = response.payload ?? '';
          if (payload.isEmpty) return;
          final act = (response.actionId != null &&
                  response.actionId!.trim().isNotEmpty)
              ? response.actionId!
              : actionOpen;
          await handleAction(noteId: payload, actionId: act);
        },
      );
      _initialized = true;
    } catch (e) {
      debugPrint('[STAMP-FOLLOWUP] Bildirim başlatma uyarısı: $e');
      _initialized = true;
    }
  }

  void _configureLocalTimeZone() {
    final targetOffset = DateTime.now().timeZoneOffset;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (loc.currentTimeZone.offset == targetOffset) {
        tz.setLocalLocation(loc);
        return;
      }
    }
  }

  Future<bool> requestPermissions() async {
    if (testMode) return true;
    try {
      if (Platform.isAndroid) {
        final androidImpl =
            _plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidImpl?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (Platform.isIOS) {
        final iosImpl = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
      return true;
    } catch (e) {
      debugPrint('[STAMP-FOLLOWUP] Bildirim izni uyarısı: $e');
      return false;
    }
  }

  Future<void> handleAction({
    required String noteId,
    required String actionId,
  }) async {
    final cb = onActionReceived;
    if (cb != null) {
      await cb(noteId, actionId);
    }
  }

  static String buildReminderBody(FollowUpNoteModel note, {bool isTr = true}) {
    final regPrefix = note.registration.trim().isNotEmpty
        ? '${note.registration.trim()} '
        : '';
    if (isTr) {
      return '$regPrefix${note.title.trim()} arızası tekrar etti mi?';
    }
    return 'Did $regPrefix${note.title.trim()} fault recur?';
  }

  Future<void> scheduleForNote(
    FollowUpNoteModel note, {
    bool isTr = true,
  }) async {
    final notifId = notificationIdForNote(note.id);
    if (note.followUpDate == null ||
        (note.noteType == FollowUpNoteType.fault &&
            note.status == FollowUpStatus.resolved)) {
      await cancelForNote(note.id);
      return;
    }

    final targetDay = note.followUpDate!;
    final now = DateTime.now();
    var targetTime = DateTime(
      targetDay.year,
      targetDay.month,
      targetDay.day,
      9,
      0,
    );
    if (targetTime.isBefore(now)) {
      targetTime = now.add(const Duration(minutes: 1));
    }

    final title =
        isTr ? 'Follow-Up Takip Hatırlatıcısı' : 'Follow-Up Reminder';
    final body = buildReminderBody(note, isTr: isTr);

    scheduledForTest[note.id] = (
      noteId: note.id,
      scheduledDate: targetDay,
      title: title,
      body: body,
    );

    if (testMode) return;

    try {
      final tzDate = tz.TZDateTime.from(targetTime, tz.local);
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: isTr
              ? 'Açık ve izlenen arıza notları için takip hatırlatıcıları'
              : 'Follow-up reminders for open and watched fault notes',
          importance: Importance.high,
          priority: Priority.high,
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction(
              actionResolved,
              isTr ? 'Çözüldü' : 'Resolved',
              showsUserInterface: true,
            ),
            AndroidNotificationAction(
              actionSnooze3Days,
              isTr ? '3 gün ertele' : 'Snooze 3d',
              showsUserInterface: true,
            ),
            AndroidNotificationAction(
              actionOpen,
              isTr ? 'Notu aç' : 'Open note',
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(),
      );

      await _plugin.zonedSchedule(
        id: notifId,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: note.id,
      );
    } catch (e) {
      debugPrint('[STAMP-FOLLOWUP] Bildirim planlama uyarısı: $e');
    }
  }

  Future<void> cancelForNote(String noteId) async {
    final notifId = notificationIdForNote(noteId);
    scheduledForTest.remove(noteId);
    if (testMode) return;
    try {
      await _plugin.cancel(id: notifId);
    } catch (_) {}
  }

  /// Uygulama açılışında veya cihaz yeniden başlatıldıktan sonra bekleyen tüm
  /// takip bildirimlerini yeniden senkronize eder.
  Future<void> syncAllScheduledReminders(
    List<FollowUpNoteModel> notes, {
    bool isTr = true,
  }) async {
    for (final note in notes) {
      if (note.followUpDate != null &&
          !(note.noteType == FollowUpNoteType.fault &&
              note.status == FollowUpStatus.resolved)) {
        await scheduleForNote(note, isTr: isTr);
      }
    }
  }
}
