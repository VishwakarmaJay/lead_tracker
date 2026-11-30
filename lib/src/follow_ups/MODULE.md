# follow_ups

**Path:** `lib/src/follow_ups/` · **Layer:** feature · **Status:** Milestone 6 done

Follow-ups for leads, with optional local reminders.

## Screens

- **Follow-ups tab** (`FollowUpsRoute`, `ui/follow_ups_page.dart`) — tabs **Overdue · Today · Upcoming · Done** with counts; opens on Overdue when something is overdue. Row: tap to edit (pending) or open the lead (done); circle to mark done; menu: Edit, Snooze 1 day, Open lead, Cancel follow-up (confirmed). **Add** → lead picker → sheet.
- **Follow-up sheet** (`ui/components/follow_up_sheet.dart`, public `showFollowUpSheet`) — what to do (defaults to "Follow up with <lead>"), quick dates (Tomorrow / In 3 days / Next week, all 10:00), date + time picker (a past time is allowed and shows as overdue), note.
- Elsewhere: lead detail **Follow-up** button and a "Follow-ups" card listing the lead's pending ones; the Log call sheet's **Follow up** chips; a badge on the Follow-ups tab with overdue + due-today.

## Reminders (`services/follow_up_service.dart`)

- Every change goes to SQLite first, then `syncReminder(id)` schedules, moves, or cancels that follow-up's reminder. The notification id **is** the follow-up's row id; `notification_id` holds it while scheduled.
- A reminder exists only for a pending follow-up of an active lead, due in the future, with reminders on.
- `resyncAll()` cancels everything and schedules again from the database: on every app start (Android drops alarms after a force-stop or update), when reminders are switched on/off, and when a lead is deleted or restored.
- Reminder errors are logged and never undo or block the follow-up.
- Tapping a reminder opens its lead (payload `lead:<id>`), also from a closed app (via `StartupResult.openLeadId`).

## Providers

- `followUpListProvider` (`FollowUpList`) → `FollowUpOverview(groups, done)`; `complete`, `cancel`, `reschedule`.
- `followUpBadgeCountProvider` — overdue + today.
- `leadFollowUpsProvider(leadId)` (`LeadFollowUps`) — one lead's pending; `complete`.
- `followUpEditorProvider` — `save(...)` create or edit.
- `followUpServiceProvider` — reads the reminders setting. (`Settings` builds a `FollowUpService` directly instead of reading this provider, to avoid a circular dependency.)
- `ref.refreshFollowUpViews(leadId:)` after writes.

## Public for other features

- `ui/components/follow_up_sheet.dart` — `showFollowUpSheet`.
- `ui/components/follow_up_tile.dart` — `FollowUpTile`, `FollowUpMenuAction`, `snoozedDueAt`.
- `ui/components/follow_up_dates.dart` — `QuickFollowUp`.

## Data

- `data/models/follow_up.dart` — `FollowUp`, `FollowUpDraft`, `FollowUpStatus`, `FollowUpWithLead`, `FollowUpGroups.from(pending, now)` (local day boundaries).
- `data/follow_up_repository.dart` — create, get, update, reschedule, complete, cancel (pending only), `setNotificationId`, `listForLead`, `listPending`, `listClosed`, `listPendingWithLeads`, `listClosedWithLeads`, `getWithLead`, `clearAllNotificationIds`.

## Depends on

`core/instances/notification_service.dart`, `settings` (reminders on/off), `leads` (lead picker).

## Tests

`test/follow_ups/` — service (schedule, move, cancel, resync, deleted leads, failures), grouping and dates, providers (editor, list actions, badge, log-call follow-up, reminders switch incl. denied permission, delete/Undo). `test/splash/startup_test.dart` — launch from a reminder; reminders rebuilt at startup.
