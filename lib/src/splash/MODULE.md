# splash

**Path:** `lib/src/splash/` · **Layer:** feature

- `startupProvider` (keepAlive) → `StartupResult(openLeadId)` — everything that must finish before the tabs open: open the database (create/migrate), load settings, initialise notifications (tap → open lead) and read the launch payload, rebuild all follow-up reminders, pull the share inbox. Notification problems are logged and never block startup.
- On success the splash opens Home, plus the lead if a reminder launched the app, otherwise Shared recordings if any are waiting.
- `SplashPage` (`SplashRoute`, initial) — shows `AppLoader`, then `replaceAll([HomeRoute, SharedInboxRoute?])`. On failure shows the `AppException` message (e.g. "saved by a newer version") with Retry, which re-opens the database too.
