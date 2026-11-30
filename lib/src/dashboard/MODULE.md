# dashboard

**Path:** `lib/src/dashboard/` · **Layer:** feature · **Status:** Milestone 7 done

`DashboardPage` (`DashboardRoute`, first tab). Pull to refresh.

- Notices: shared recordings waiting (→ Shared recordings); no backup / none in 14 days (→ Backup & storage).
- Four tiles — **Leads**, **Hot leads**, **Calls today**, **Follow-ups due** (overdue + rest of today). Tapping opens the matching tab; Hot leads and the status chips also set the Leads filter.
- **By status** chips with counts.
- **Next follow-ups** (5, overdue first; circle marks done) and **Latest calls** (5), each with *See all*.
- First run (no leads): a welcome with **Add lead** / **Import**.

## Data

`data/dashboard_repository.dart` — `DashboardRepository.load()` → `DashboardSummary`. Every number is a SQL query (active leads only; "today" = local day); nothing is cached or stored as a counter.

`dashboardProvider` is re-read by `refreshLeadViews`, `refreshFollowUpViews`, and when the app returns to the front.

## Accessibility

Tiles are single buttons read as "12 Leads"; headings are marked as headings; tiles grow with the text size (tested at 2×).

## Tests

`test/dashboard/` — repository counts and caps; page content, 2× text size without overflow, first-run welcome.
