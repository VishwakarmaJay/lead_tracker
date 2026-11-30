import 'package:lead_tracker/core/instances/notification_service.dart';

/// Records reminders instead of showing them.
class FakeNotifications implements ReminderNotifications {
  FakeNotifications({
    this.systemAllowed = true,
    this.grantOnRequest = true,
    this.launchedWith,
  });

  bool systemAllowed;
  bool grantOnRequest;
  String? launchedWith;

  /// id → scheduled reminder.
  final scheduled =
      <int, ({String title, String body, DateTime at, String? payload})>{};
  int permissionRequests = 0;
  void Function(String? payload)? onTap;

  @override
  Future<void> initialize(void Function(String? payload) onTap) async =>
      this.onTap = onTap;

  @override
  Future<String?> launchPayload() async => launchedWith;

  @override
  Future<bool> areEnabled() async => systemAllowed;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (grantOnRequest) {
      systemAllowed = true;
    }
    return grantOnRequest;
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    String? payload,
  }) async {
    scheduled[id] = (title: title, body: body, at: at, payload: payload);
  }

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);

  @override
  Future<void> cancelAll() async => scheduled.clear();
}
