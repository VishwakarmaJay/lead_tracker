# shared

**Path:** `lib/src/shared/` · **Layer:** shared widgets and app-wide providers

## Components

| File | Use |
| --- | --- |
| `app_loader.dart` | `AppLoader` — loading state |
| `app_error.dart` | `AppError(message, onRetry)` — error state |
| `app_empty_widget.dart` | `AppEmptyWidget(title, message, icon, action)` — empty state |
| `app_confirmation.dart` | `showAppConfirmation(...)` → `bool`; `destructive: true` for deletes |
| `app_snack_bar.dart` | `'message'.showSnackBar(actionLabel:, onAction:)` from widgets or notifiers (e.g. Undo) |
| `lead_tracker_logo.dart` | `LeadTrackerLogo(size:)` — the app icon drawn in code |
| `app_section.dart` | `AppOverline` (upper-case label), `AppSectionStrip` (tinted full-width list strip, e.g. "TODAY · 4 calls"), `AppSectionHeader` (heading above cards, e.g. "ATTENTION REQUIRED · 1 task"), `AppTag` (small tinted label, e.g. "Interested") |
| `app_tab_header.dart` | `AppTabHeader(title:, actions:)` — logo + "LEAD TRACKER" overline + title app bar for tab screens (Dashboard, Leads) |

## Providers

- `phoneNormalizerProvider` — `PhoneNormalizer` with the Settings default country code.

- `busyOperationsProvider` (keepAlive) — counter of running imports/copies/transactions. Wrap them in `ref.read(busyOperationsProvider.notifier).track(() => ...)`. The update banner disables **Restart now** while it is above zero.
