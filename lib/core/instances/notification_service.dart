import 'dart:ui' show Color;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:timezone/timezone.dart' as tz;

part 'notification_service.g.dart';

/// Local notifications for follow-up reminders, behind an interface so tests
/// (and any feature) never call the plugin directly.
abstract interface class ReminderNotifications {
  /// Must run before anything else. [onTap] gets the payload of a reminder
  /// the user tapped while the app was running.
  Future<void> initialize(void Function(String? payload) onTap);

  /// Payload of the reminder that launched the app from closed, if any.
  Future<String?> launchPayload();

  /// Whether Android currently allows this app to post notifications.
  Future<bool> areEnabled();

  /// Asks for the notification permission (Android 13+). True if granted.
  Future<bool> requestPermission();

  /// Shows a reminder at [at]. Inexact: Android may deliver it a few
  /// minutes late to save battery.
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    String? payload,
  });

  Future<void> cancel(int id);

  Future<void> cancelAll();
}

class LocalReminderNotifications implements ReminderNotifications {
  LocalReminderNotifications([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'follow_ups',
      'Follow-up reminders',
      channelDescription:
          'Reminders for follow-ups you schedule in Lead '
          'Tracker.',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      // White "L·" mark (drawable-*/ic_notification.png), tinted indigo.
      icon: 'ic_notification',
      color: Color(0xFF3949AB),
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize(void Function(String? payload) onTap) async {
    await _plugin.initialize(
      const InitializationSettings(
        // Status-bar icons must be white on transparent; the full-colour
        // launcher icon would show as a white square.
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
  }

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) {
      return null;
    }
    return details.notificationResponse?.payload;
  }

  @override
  Future<bool> areEnabled() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    String? payload,
  }) {
    // One-off reminders at an exact instant: UTC needs no time-zone database
    // or extra plugin, and the phone shows it in local time.
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(at.toUtc(), tz.UTC),
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}

/// keepAlive: the plugin is initialised once per launch.
@Riverpod(keepAlive: true)
ReminderNotifications notificationService(Ref ref) =>
    LocalReminderNotifications();
