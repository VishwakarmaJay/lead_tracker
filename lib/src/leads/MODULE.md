# leads

**Path:** `lib/src/leads/` · **Layer:** feature · **Status:** Milestone 2 done

## Screens

| Route | Page | What |
| --- | --- | --- |
| `LeadsRoute` (tab) | `ui/leads_page.dart` | `AppTabHeader` (import action), search (debounced), status/temperature filter buttons, sort toggle (A–Z / Recent = last added or edited), lead count, list, **Add lead** |
| `LeadDetailRoute(leadId)` `/leads/:id` | `ui/lead_detail_page.dart` | Name card; status dropdown + four temperature tiles card; Call / WhatsApp / Log call / Add recording / Follow-up; contact card (copy number, open email / website); Follow-ups with *Schedule*; Activity card with event count and **Redial** on no-answer/busy calls; delete with Undo |
| `LeadFormRoute(leadId?)` | `ui/lead_form_page.dart` | Add or edit. Live phone hint, warns on unrecognised or duplicate numbers, discard prompt |

Sections: `ui/sections/lead_{header,actions,info,timeline}_section.dart`.

## Providers

- `leadListFilterProvider` (`LeadQuery`: text, status, temperature, `LeadSort`) + `leadListProvider` — the Leads tab. `clearFilters` keeps the search text and sort.
- `leadStatusCountsProvider` / `leadTemperatureCountsProvider` — per-option counts in the filter sheets (with the current search and the other filter). The sheets apply on **Apply filter**; Cancel keeps the old filter.
- `leadSearchProvider(text)` — the lead picker.
- `leadDetailProvider(leadId)` (`LeadDetail`) — `setStatus`, `setTemperature` (optimistic), `delete`, `restore`.
- `leadTimelineProvider(leadId)` (`LeadTimeline`) — `List<TimelineEntry>`: `TimelineCall` and `TimelineRecording`, newest first; a linked recording sits just above its call (`buildTimeline`). `deleteCall`.

The detail screen's actions include **Add recording** (file-picker fallback → recording import with this lead chosen) and **Follow-up** (`showFollowUpSheet`). `ui/sections/lead_follow_ups_section.dart` lists the lead's pending follow-ups (hidden when none). Deleting or restoring a lead rebuilds follow-up reminders, so a deleted lead's reminders stop.
- `leadEditorProvider` (`LeadEditor`) — `save`, `findDuplicates`, `isPhoneRecognised`.
- `lead_refresh.dart` — `ref.refreshLeadViews(leadId:)` after any write.
- Validation: `validateLeadName/Phone/Email`, `leadDraftFromInput` in `providers/lead_form_provider.dart`.

## Public for other features

- `ui/components/lead_picker_sheet.dart` — `showLeadPicker(context, title:, subtitle:, allowAddLead:)` → `Lead?` (search with match highlight, count strip, temperature tags; `allowAddLead` adds an "Add new lead" footer that closes the picker and opens the form). `highlightMatch`.
- `ui/components/lead_labels.dart` — `status.label/color`, `temperature.label/color/icon`, `leadInitials`, `LeadAvatar` (two initials; temperature shown by ring colour **and** an icon, read out as "Hot lead"), `LabelPill` (shrinks with large text).

The lead row wraps onto two lines with large text sizes instead of overflowing (tested at 2×).

## Data

- `data/models/lead.dart` — `Lead`, `LeadDraft`, `LeadQuery`, `LeadStatus`, `LeadTemperature`.
- `data/lead_repository.dart` — search (sort A–Z or recent), `countByStatus` / `countByTemperature`, get, create (one or many, one transaction), update, soft delete/restore, `findByNormalizedPhone` → list, `activeNamesByNormalizedPhone` (import duplicate check).

The Leads tab links to the import wizard (`ImportRoute`) from the app bar and the empty state.

## Depends on

`calls` (public: `showLogCallSheet`, `CallLogTile`, `pendingCallTrackerProvider`), `core/instances/phone_launcher.dart`, `src/shared/providers/phone_normalizer_provider.dart`.

## Tests

`test/leads/` — repository, form/validators/editor, list/detail providers, widgets.
