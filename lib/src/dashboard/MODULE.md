# dashboard

**Path:** `lib/src/dashboard/` · **Layer:** feature · **Status:** Milestone 7 done

`DashboardPage` (`DashboardRoute`, first tab). Pull to refresh. Layout follows the Stitch dashboard design (`docs/design/GOOGLE_STITCH_PROMPTS.md`).

- Header: `LeadTrackerLogo` + "LEAD TRACKER" caption + "Dashboard" title, hairline divider below. No avatar or "offline" pill (single user, always offline).
- Notices, one at a time: shared recordings waiting (→ Shared recordings), else no backup / none in 14 days (→ Backup & storage).
- Four metrics in two rows — **Leads**, **Hot leads**, **Calls today**, **Follow-ups due** (overdue + rest of today; red only when above 0). Tapping opens the matching tab; Hot leads and the status pills also set the Leads filter.
- **By status** outline pills with counts.
- **Next follow-ups** (5, overdue first; circle marks done) and **Latest calls** (5), each in a card with dividers and *See all*.
- First run (no leads): a welcome with **Add lead** / **Import**.

## Data

`data/dashboard_repository.dart` — `DashboardRepository.load()` → `DashboardSummary`. Every number is a SQL query (active leads only; "today" = local day); nothing is cached or stored as a counter.

`dashboardProvider` is re-read by `refreshLeadViews`, `refreshFollowUpViews`, and when the app returns to the front.

## Accessibility

Tiles are single buttons read as "12 Leads"; headings are marked as headings; tiles grow with the text size (tested at 2×).

## Tests

`test/dashboard/` — repository counts and caps; page content, 2× text size without overflow, first-run welcome.
