# calls

**Path:** `lib/src/calls/` · **Layer:** feature · **Status:** Milestone 2 done (manual calls); system sync is Milestone 5 if the POC passes

## Screens

`CallsPage` (`CallsRoute`, tab) — `AppTabHeader`; calls logged in Lead Tracker, newest first, grouped by day under pinned strips ("TODAY · 4 calls"). Row: type icon (red when unanswered), "Name • outcome tag", time · duration, summary; tap opens the lead. **Log call** → lead picker (with *Add new lead*) → log sheet. The empty state says clearly that it isn't the phone's call history.

## Providers

- `recentCallsProvider` — `listRecentWithLeads()`.
- `leadCallsProvider(leadId)` — one lead's calls, for linking a recording to a call.
- `callLogEditorProvider` (`CallLogEditor`) — `save(CallLogInput, existing:)`: manual call (copies the lead's phone/name onto the call), edit, optional lead temperature change.
- `pendingCallTrackerProvider` (keepAlive, `PendingCallTracker`) — `dial(lead)` opens the dialer via `PhoneLauncher` and remembers the call; the home shell calls `markLeftApp()` on hide and `takeOnReturn()` on resume to open the Log call sheet (only if the app really went to the background, within 3 hours).

## Public for other features

- `ui/components/log_call_sheet.dart` — `showLogCallSheet(context, leadId:, leadName:, currentTemperature:, existing:, calledAt:)` → `bool` saved. New calls can also add a follow-up (No / Tomorrow / In 3 days / Next week) — `CallLogInput.followUpAt`, created through the follow-up service with the summary as its note.
- `ui/components/call_log_tile.dart` — `CallLogTile` (with `leadName`: name + outcome tag + chevron, plain summary; without: outcome title, summary bubble).
- `ui/components/call_labels.dart` — `callType.label/icon/color`, `disposition.label/color`, `call.outcomeLabel/outcomeColor/unanswered`.

## Data

- `data/models/call_log.dart` — `CallLog`, `CallLogDraft`, `CallLogWithLead`, `CallSource`, `CallType`, `CallDisposition` (user-chosen, never inferred).
- `data/call_log_repository.dart` — create, get, update, link/unlink lead, delete, `listForLead`, `listRecent`, `listRecentWithLeads`.

## Tests

`test/calls/` — repository, editor, pending-call tracker.
