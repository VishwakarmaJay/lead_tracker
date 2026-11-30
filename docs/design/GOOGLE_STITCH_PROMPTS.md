# Google Stitch prompt pack — Lead Tracker

Stitch produces the best screens from **one focused prompt per screen**, not one long brief. Use this pack in order:

1. **Prompt 0 (project setup):** paste it first. It sets the product, the visual direction, and the design system.
2. **Screen prompts 1–22:** paste one at a time in the same Stitch project. Each repeats the essentials, so it also
   works on its own.
3. **Refinement prompts:** after a screen is generated, fix one thing at a time.

Everything here describes the app **as it is built** (labels, fields, states, order). Stitch only draws the screens;
the behaviour already exists in code. Colours match `lib/src/theme/app_color.dart`, so a generated design can be
implemented without inventing new tokens.

**Stitch settings:**

| Setting | Value |
|---|---|
| Device | **Mobile app** (Android) |
| Theme | **Light** first; regenerate key screens in Dark afterwards (Prompt 22) |
| Font | **Inter** (or the closest neutral grotesque with tabular figures) |
| Corner roundness | Medium (8–12 px) |
| Primary colour | `#3949AB` light / `#9FA8DA` dark |

**Tips:**

- Change one thing per follow-up prompt.
- Refer to parts by name ("the metric tiles", "the Activity list", "the bottom bar").
- If a screen comes back looking like a template, paste the **Anti-generic** refinement.
- Sample data is fictional. Keep it realistic for an Indian freelancer (Indian names, +91 numbers, small businesses).

---

## The product in one page (context for every prompt)

**Lead Tracker** is a private, offline, single-user Android app for a freelancer who calls prospective clients.
The user imports a spreadsheet of prospects, calls them through the phone's own dialer, writes down what was
discussed, rates how interested each lead is, attaches call recordings made by Google Phone, and schedules
follow-ups. Everything stays on the phone. No login, no accounts, no team, no cloud.

It is a **tool**, used many times a day in short bursts: open a lead → call → note → set a follow-up → next.
The design must make that loop fast and calm.

**Core concepts**

| Concept | Values |
|---|---|
| Lead status (where the deal is) | New · Contacted · Qualified · Proposal sent · Won · Lost |
| Lead temperature (how interested) | Unrated · Hot · Warm · Cold — a lead can be Hot *and* Proposal sent |
| Call type | Outgoing · Incoming · Missed |
| Call outcome (chosen by the user) | Connected · Interested · Follow up · Not interested · No answer · Busy · Wrong number · Other |
| Follow-up | a task for a lead at a date and time: Pending → Done or Cancelled; shown as Overdue / Today / Upcoming / Done |
| Recording | an audio file shared from Google Phone, attached to a lead and optionally to one of its calls |

**Navigation**

- Bottom bar, 5 tabs: **Dashboard · Leads · Calls · Follow-ups · Settings**. The Follow-ups tab can show a small
  count badge (overdue + due today).
- Pushed screens (back arrow, no bottom bar): Lead detail, Add/Edit lead, Import, Shared recordings, Save recording,
  Recording player, Backup & storage.
- Bottom sheets: Log call, New follow-up, Choose a lead, filter pickers.
- A slim update banner can sit directly above the bottom bar on every tab ("A new update is available — Update").

---

## Prompt 0: project setup and design system

```
Design an Android app called "Lead Tracker": a private, offline tool for a freelancer to manage prospective clients. The user imports a list of leads from Excel/CSV, calls them using the phone's dialer, logs what was discussed, rates interest (Hot / Warm / Cold), attaches call recordings, and schedules follow-ups. Single user, no login, no team features, no cloud.

Visual direction: minimal, quiet, and precise — like a well-made native utility (think Google's own Phone, Contacts or Files apps, or Linear on mobile). The content is the interface. It must NOT look AI-generated or "vibe coded":
- no gradients, no glassmorphism, no neumorphism, no glow, no drop-shadow stacks
- no illustrations, mascots, emoji, 3D icons, or stock photos
- no hero banners, no oversized headings, no marketing copy, no "Welcome back!" greetings
- no rainbow of colours: one accent colour, plus a few colours that carry meaning
- no cards inside cards; prefer plain lists with hairline dividers
- no decorative charts; numbers are shown as numbers

Design system (Material 3, Android):
- Light theme: background #F7F7FA, surface #FFFFFF, hairline border #E2E3EA, text #1B1C22, secondary text #61636E.
- Dark theme: background #121318, surface #1B1C22, raised #22232B, border #34353F, text #E6E6EE, secondary text #A3A4B0.
- One accent: indigo #3949AB (dark theme #9FA8DA), used only for primary buttons, selected states, links and focus.
- Meaning colours, used only where they mean something: success #2E7D32, warning #B26A00, danger #C62828; lead temperature Hot #D84315, Warm #F9A825, Cold #1E88E5, Unrated = secondary grey.
- Never use colour alone: temperature always has an icon too (flame = Hot, sun = Warm, snowflake = Cold); "Overdue" is written, not only red.
- Typography: Inter. Screen title 20 semibold, section title 16 semibold, body 14 regular, labels 14 semibold, captions 12. Tabular figures for numbers, times and phone numbers.
- Spacing on a 4/8 px grid, 16 px side margins. Corner radius 12 for cards and sheets, 8–10 for inputs and buttons, full pill for small status labels.
- Lists: 56–72 px rows, a leading 40 px circle avatar with the lead's initial, title + one-line subtitle, trailing action. Dividers are 1 px hairlines.
- Status label ("pill"): small, rounded, 12 px text on a 12% tint of its colour.
- Icons: Material Symbols Outlined, 24 px, filled when selected.
- Buttons: one filled primary per screen at most; secondary actions are outlined or text buttons.
- Bottom navigation bar (Material 3) with 5 destinations: Dashboard (grid), Leads (people), Calls (phone), Follow-ups (calendar), Settings (gear).
- Sample data: Indian names and businesses (Asha Rao · Pixel Works, Bharat Shah · Shah Traders, Chitra Menon · Menon Interiors), +91 phone numbers formatted "98765 43210", times like "Today, 3:05 PM".

Start with the Dashboard screen described next.
```

---

## Screen prompts

### 1. Dashboard (first tab, with data)

```
Lead Tracker, light theme, Dashboard tab selected in the bottom bar. Minimal, no decoration. Top app bar: title "Dashboard" (left-aligned, 20 semibold), nothing on the right.

Top to bottom, 16 px margins:
1. One quiet notice row (light indigo tint 8%, radius 12, cloud-upload icon, chevron): "It's been a while since your last backup." Only one notice at a time.
2. Four number tiles in a 2×2 grid, equal size, white surface, 1 px border, radius 12. Each: a small 20 px outline icon at the top, a big number (28 px, semibold, tabular), and a 12 px label under it:
   - "24 · Leads" (people icon, indigo)
   - "5 · Hot leads" (flame icon in #D84315)
   - "3 · Calls today" (phone icon, indigo)
   - "2 · Follow-ups due" (calendar icon; the number and icon in red #C62828 because it is above zero)
3. Section title "By status", then a wrap of outlined chips: "New · 11", "Contacted · 6", "Proposal sent · 4", "Won · 2", "Lost · 1".
4. Section title "Next follow-ups" with a text button "See all" on the right. A white list card with 3 rows: an empty circle to tick it off on the left (red outline when overdue), title "Send revised quote", subtitle "Asha Rao · Overdue · Yesterday, 6:00 PM" (in red), then "Call back after 6" — "Bharat Shah · Today, 6:30 PM", then "Share portfolio link" — "Chitra Menon · Tomorrow, 10:00 AM".
5. Section title "Latest calls" with "See all". A white list card with 3 rows: leading round tinted icon for call type (outgoing arrow), title "Asha Rao · Interested", subtitle "Today, 3:05 PM · 5m 12s" and a second line with the summary "Wants a quote for the full website redesign" (max 2 lines).

No charts, no greeting, no avatar, no hero area.
```

### 2. Dashboard — first run (no leads yet)

```
Lead Tracker, light theme, Dashboard tab selected. The user has no leads yet. App bar "Dashboard".

Centered vertically: a 48 px outline icon (waving hand or people) in secondary grey, title "Welcome to Lead Tracker" (16 semibold), one line of secondary text "Add your prospects one by one, or import a list from Excel or CSV.", then two buttons side by side: filled "Add lead" (person-add icon) and outlined "Import" (upload-file icon).

Nothing else on the screen. Calm and empty — no illustration.
```

### 3. Leads list

```
Lead Tracker, light theme, Leads tab selected. App bar: title "Leads", one icon button on the right: upload-file icon (tooltip "Import from Excel or CSV").

Under the app bar:
1. A full-width outlined search field, 48 px, search icon, placeholder "Search name, company, email, phone".
2. A row of two filter chips: "Status" and "Temperature" (when a filter is active the chip is selected and shows its value, e.g. "Hot" with a flame icon, and a text button "Clear" appears).
3. A plain list (no card), hairline dividers, 8 rows. Each row:
   - Leading 40 px circle with the initial, tinted and ringed in the temperature colour; a tiny temperature icon sits on the bottom-right of the circle (flame / sun / snowflake; none for Unrated).
   - Title: lead name, 14 semibold, one line.
   - Subtitle: a small status pill ("Proposal sent") followed by "Pixel Works · 98765 43210" in secondary 12 px. One row shows a small amber warning triangle before the subtitle, meaning the phone number couldn't be recognised.
   - Trailing: a phone icon button in indigo (call).
   Use: Asha Rao (Hot, Proposal sent, Pixel Works), Bharat Shah (Warm, Contacted, Shah Traders), Chitra Menon (Unrated, New, Menon Interiors), Dev Mehta (Cold, Lost), Esha Kapoor (Hot, Qualified, Kapoor & Sons), Farhan Ali (Warm, New, Ali Logistics), Gauri Joshi (Unrated, New), Jaya Nair (Warm, Contacted, Nair Consulting).
4. A Material 3 extended floating action button at bottom-right above the bottom bar: person-add icon + "Add lead".
```

### 4. Leads — filter sheet and empty results

```
Lead Tracker, light theme. Two small variants side by side:

A) A bottom sheet with a drag handle, title "Filter by status" (16 semibold), then a plain list: "Any" (with a check mark), "New", "Contacted", "Qualified", "Proposal sent", "Won", "Lost". Tapping one closes the sheet.

B) The Leads screen with the search "xyz" typed and no matches: centered filter-off icon in grey, "No leads match", secondary text "Try another search or clear the filters.", outlined button "Clear filters".
```

### 5. Add / Edit lead

```
Lead Tracker, light theme, pushed screen (no bottom bar). App bar: back arrow, title "Add lead", text button "Save" on the right (indigo).

A single column form with 16 px gaps, outlined Material 3 text fields:
- "Name *"
- "Phone *" with live helper text under it: "Saved for matching as +919876543210" (secondary grey). Variant: when the number can't be read, the helper turns amber: "Can't recognise this number — it won't be matched automatically."
- "Company", "Email", "Website", "Source" (hint "Where you found them, e.g. LinkedIn")
- Label "Status" then a dropdown field showing "New"
- Label "Temperature" then a row of 4 choice chips with icons: Unrated, Hot (flame), Warm (sun), Cold (snowflake); "Unrated" selected
- "Notes", multi-line (3 lines)

Error state variant: after tapping Save with empty fields, "Enter a name." and "Enter a phone number." appear under the fields in red.

No section headers, no cards around the fields, no illustration.
```

### 6. Lead detail (most important screen)

```
Lead Tracker, light theme, pushed screen. App bar: back arrow, title "Asha Rao", trailing icons: edit (pencil) and a three-dot menu.

Content, top to bottom, 16 px margins:
1. Header: 44 px temperature-ringed avatar "A" with a flame badge, next to "Asha Rao" (20 semibold) and "Pixel Works" (secondary).
2. Status row: caption "Status" then an inline dropdown "Proposal sent ▾". Below it 4 choice chips with icons: Unrated · Hot (selected, flame in #D84315) · Warm · Cold.
3. An action row that wraps: filled "Call" (phone icon) — outlined "WhatsApp" — outlined "Log call" — outlined "Add recording" — outlined "Follow-up". The filled Call button is the only filled button on the screen.
4. Contact card (white, border, radius 12), dense rows with leading outline icons: phone "98765 43210", email "asha@pixelworks.in", globe "pixelworks.in", place "LinkedIn", notes "Needs a new website before Diwali".
5. Section "Follow-ups": a card with one row — empty circle, "Send revised quote", "Tomorrow, 10:00 AM".
6. Section "Activity" (newest first), a plain list:
   - Recording row: tinted round waveform icon, "Recording · 4:12", "From the call on Today, 3:05 PM", trailing play-circle icon.
   - Call row: tinted outgoing-call icon, "Interested", "Today, 3:05 PM · 5m 12s", summary "Wants a quote for the full website redesign by Friday", trailing small waveform icon (has a recording) and a three-dot menu.
   - Call row: missed-call icon in red, "No answer", "Yesterday, 11:20 AM".

Quiet and readable; this screen is used dozens of times a day.
```

### 7. Log call (bottom sheet)

```
Lead Tracker, light theme. A tall bottom sheet over the lead detail screen (dimmed), drag handle, radius 16 top corners.

Content:
- "Log call" (20 semibold) and "Asha Rao" (secondary) under it.
- A row: clock icon, "Today, 3:05 PM", pencil icon at the end (tap to change).
- Segmented button with icons: Outgoing (selected) | Incoming | Missed.
- Label "Outcome", then a wrap of choice chips: Connected, Interested (selected), Follow up, Not interested, No answer, Busy, Wrong number, Other.
- Outlined multi-line field "What was discussed?" with hint "Budget, requirements, what you promised…".
- Outlined field "Duration (minutes, optional)".
- Label "Follow up", chips: No (selected), Tomorrow, In 3 days, Next week.
- Label "Lead temperature", chips with icons: Unrated, Hot (selected), Warm, Cold.
- Full-width filled button "Save".

Dense but breathable; everything reachable with one thumb.
```

### 8. Calls tab

```
Lead Tracker, light theme, Calls tab selected. App bar "Calls".

A plain list with hairline dividers, newest first. Each row: a 40 px round tinted icon for the call type (outgoing arrow indigo, incoming arrow indigo, missed red), title "Lead name · Outcome" (e.g. "Bharat Shah · Follow up"), subtitle "Today, 1:40 PM · 2m 05s", and an optional second line with the summary (max 3 lines). Show 7 rows across today and yesterday.

Extended floating button bottom-right: notes icon + "Log call".

Empty-state variant: phone icon, "No calls logged yet", secondary "Calls you log from a lead show up here. Lead Tracker doesn't read your phone's call history.", outlined button "Log a call".
```

### 9. Choose a lead (bottom sheet)

```
Lead Tracker, light theme. A tall bottom sheet (80% height), drag handle. Title "Who did you call?" (20 semibold). An outlined search field with search icon, placeholder "Name, company, or phone", focused with the keyboard open. Below: a list of matching leads, each with the temperature-ringed initial avatar, name, and "Company · phone" subtitle. Tapping a row picks it.
```

### 10. Follow-ups tab

```
Lead Tracker, light theme, Follow-ups tab selected; the tab in the bottom bar shows a small red badge "2". App bar "Follow-ups" with a scrollable tab row underneath: "Overdue (1)", "Today (1)" (selected), "Upcoming (4)", "Done".

The Today list, hairline dividers. Each row: a leading empty circle button (tap = done), title "Call back after 6" (14 semibold), subtitle "Bharat Shah · Today, 6:30 PM", optional note line "Asked about pricing", trailing three-dot menu (Edit, Snooze 1 day, Open lead, Cancel follow-up).

Overdue variant: the circle outline and the subtitle are red and start with the word "Overdue · ".
Done variant: rows show a filled check (or a crossed circle for cancelled), the title struck through, subtitle "Done Today, 11:02 AM".

Extended floating button: alarm-add icon + "Add".
Empty variant per tab: calendar-check icon, "Nothing else due today".
```

### 11. New follow-up (bottom sheet)

```
Lead Tracker, light theme. Bottom sheet with drag handle. "New follow-up" (20 semibold), "Asha Rao" (secondary).

- Outlined field "What to do" prefilled "Follow up with Asha Rao".
- Row of action chips: "Tomorrow", "In 3 days", "Next week".
- A row: calendar icon, "Tomorrow, 10:00 AM", pencil icon (opens date and time pickers). Variant: if the time is in the past, an amber caption under it: "This time has passed — it will show as overdue."
- Outlined multi-line field "Note (optional)".
- Full-width filled "Save".
```

### 12. Import — choose file

```
Lead Tracker, light theme, pushed screen. App bar: back arrow, "Import leads".

Centered column with 20 px padding: a 56 px upload-file icon in indigo, title "Import from Excel or CSV" (20 semibold), then a white card listing what the file needs as short bullet lines:
• Column names in the first row.
• A name and a phone column (required).
• Optional: company, email, website, source, notes.
• You'll match the columns and check every row before anything is saved.
Then a full-width filled "Choose file" button with a folder icon.

Error variant: a red error-outline icon with "Choose an Excel (.xlsx) or CSV (.csv) file." above the button.
```

### 13. Import — match columns

```
Lead Tracker, light theme, pushed screen. App bar: back arrow, "Match columns".

- "leads_sample.csv" (16 semibold) and "12 rows with data" (secondary).
- (Only for Excel files) an outlined dropdown "Sheet: Prospects (40 rows)".
- Secondary text: "Match each field to a column in your file. We guessed from the column names — check them."
- Seven outlined dropdown fields, each with a tiny sample line under it:
  "Name *" → "Full Name" (e.g. Asha Rao · Bharat Shah · Chitra Menon)
  "Phone *" → "Mobile No." (e.g. 98765 43210 · +91 91234 56789 · 09900011122)
  "Company" → "Company"
  "Email" → "Email"
  "Website" → "— Not in this file —"
  "Source" → "Lead Source"
  "Notes" → "Remarks"
- A bottom bar with a subtle top border and one full-width filled button "Check rows".
```

### 14. Import — review rows

```
Lead Tracker, light theme, pushed screen. App bar: back arrow, "Review import".

1. A stack of compact summary rows (white card each, radius 12), each with a leading meaning icon, a label, and the count on the right:
   - green check: "Ready to import" — 8
   - amber help icon: "Number can't be recognised" — 1, with a switch underneath: "Import these too (they won't be matched to calls automatically)"
   - amber people icon: "Number already saved" — 2, with a switch: "Import as new leads anyway (saved leads are never changed)"
   - grey copy icon: "Repeated in this file (skipped)" — 1
   - red error icon: "Missing name or phone (skipped)" — 2
2. Section "Rows": a dense list; each row has the outcome icon, the name, and "Row 5 · 91234 56789 · Same number as row 2", trailing "Import" (green) or "Skip" (grey). Skipped rows at 55% opacity.
3. Bottom bar: outlined "Back" and a wide filled "Import 8 leads".
```

### 15. Import — finished

```
Lead Tracker, light theme. App bar "Import finished". Centered: a 64 px green check-circle icon, "Imported 8 leads" (20 semibold), "4 rows were skipped." (secondary), a filled "View leads" button and a text button "Import another file" under it. Nothing else.
```

### 16. Shared recordings (inbox)

```
Lead Tracker, light theme, pushed screen. App bar: back arrow, "Shared recordings".

A list of white cards (radius 12, 12 px gap). Each card: audio-file icon in indigo + file name "Call recording Asha Rao 2026-11-25.m4a" (14 semibold); caption "Shared Today, 3:12 PM · 412 KB · audio/mp4"; a right-aligned row of buttons: text "Discard" and filled "Save to a lead".

Failed variant card: red error icon, file name, caption, then red text "Permission to read the file has expired. Share it again." and a single text button "Dismiss".

Empty variant: share icon, "Nothing waiting", secondary text "In Google Phone, open a recorded call, tap Share, and pick Lead Tracker. Or pick an audio file from your phone.", outlined button "Pick an audio file".
```

### 17. Save recording

```
Lead Tracker, light theme, pushed screen. App bar: back arrow, "Save recording".

1. A white card: audio-file icon + "Call recording Asha Rao.m4a", caption "412 KB · audio/mp4", a caption "Listen to check who the call is with.", then a compact audio player: round filled play button, a seek slider, a "1×" speed text button, and times "0:42" / "4:12" under the slider in tabular figures.
2. Section "Who is this call with?". Before choosing: an outlined button "Choose lead" and below it caption "Called recently" with action chips "Asha Rao · 3:05 PM", "Bharat Shah · 1:40 PM". After choosing: a card row with the lead's avatar, "Asha Rao", "Pixel Works · 98765 43210", and a text button "Change".
3. Section "Link to a logged call (optional)": a list of radio-style rows: "Don't link to a call", "Today, 3:05 PM — Interested · Wants a quote…" (selected), "Yesterday, 11:20 AM — No answer".
4. Outlined multi-line "Notes (optional)".
Bottom: full-width filled "Save to Asha Rao" (disabled state reads "Choose a lead to save").
```

### 18. Recording player

```
Lead Tracker, light theme, pushed screen. App bar: back arrow, "Recording", trailing delete (trash) icon.

1. A white card containing the player: big round filled play/pause button on the left, a seek slider filling the rest, "1.5×" speed button at the end, times "1:05" and "4:12" below in tabular figures.
2. Plain info rows with leading outline icons: person "Asha Rao" (subtitle "Lead", chevron), calendar "Today, 3:12 PM" (subtitle "Saved from Google Phone"), file "Call recording Asha Rao.m4a" (subtitle "412 KB · audio/mp4"), notes "Discussed pricing and timeline" with a pencil icon.
3. Section "Linked call" with the same radio-style call list as the Save recording screen.

Missing-file variant: the player card shows red text "The audio file is missing from this phone."
```

### 19. Settings

```
Lead Tracker, light theme, Settings tab selected. App bar "Settings". Grouped plain list with small indigo section captions (12 px):

- "Appearance": a segmented button System | Light | Dark (System selected).
- "Reminders": a switch row with bell icon, title "Follow-up reminders", subtitle "A notification when a follow-up is due. Android may deliver it a few minutes late to save battery." Variant when notifications are blocked by Android: an amber warning row under it.
- "Shared files": inbox icon, "Shared files", "Recordings shared from Google Phone".
- "Your data": cloud-upload icon, "Backup & storage", "Last backup Today, 10:42 PM".
- "About": info icon, "Version", "1.0.0 (1) · patch 2".

No profile, no account, no sign-out — there is none.
```

### 20. Backup & storage

```
Lead Tracker, light theme, pushed screen. App bar: back arrow, "Backup & storage".

1. Section "Backup": secondary paragraph "One file with all your leads, calls, follow-ups, settings and recordings. Save it somewhere off this phone — Google Drive or a computer — so a lost or reset phone doesn't lose your data. Nothing is uploaded unless you choose a cloud folder." Then "Last backup: Today, 10:42 PM" (14 semibold; amber "No backup saved yet." variant). Full-width filled "Back up now" with a save icon.
2. Section "Restore": secondary text "Replaces everything in Lead Tracker with a backup. A safety copy of your current data is kept on this phone first." Full-width outlined "Restore from a backup…".
3. Section "Storage" with a refresh icon button on the right. A white card list of rows, each "label" + caption "size · files", some with a trailing text button:
   Total — 24.6 MB
   Database — 312 KB · 2 files
   Recordings — 23.9 MB · 41 files
   Shared recordings waiting — 412 KB · 1 file
   Unused recording files — 0 B
   Safety copies from restores — 0 B
   Database copies from upgrades — 96 KB · 1 file  [Delete]
   Temporary files — 0 B  [Clear]

Busy variant: a thin linear progress bar at the top of the content with "Preparing backup…" under it, and both buttons disabled.
```

### 21. Dialogs and banners (component sheet)

```
Lead Tracker, light theme. A component sheet with these pieces, each on its own:

1. Destructive confirmation dialog: title "Replace all data with this backup?", body "Backup from 25 Nov 2026, 10:42 PM: 24 leads, 56 calls, 12 follow-ups, 41 recordings. Everything currently in Lead Tracker is replaced. A safety copy of your current data is kept on this phone. Lead Tracker restarts when done.", buttons text "Cancel" and red filled "Restore".
2. Dialog "Already saved": "This exact recording was saved to Asha Rao on 25 Nov 2026, 3:12 PM." Buttons "Discard this copy" (text) and "Open it" (filled).
3. Update banner that sits above the bottom navigation bar, full width, indigo background, white text: system-update icon, "A new update is available" / "Get the latest improvements in one tap.", and a white "Update" button. Second state: check icon, "Update ready" / "Restart the app to apply the latest changes.", button "Restart now".
4. Snack bar: "Asha Rao deleted" with action "Undo".
5. States: a loading state (a single centered indeterminate spinner), an error state (error-outline icon, "Could not save or load your data.", outlined "Retry"), and an empty state (grey icon, title, one line of explanation, one button).
```

### 22. Dark theme pass

```
Regenerate the Dashboard, Leads list, Lead detail and Follow-ups screens in the dark theme with exactly the same layout: background #121318, surfaces #1B1C22, raised cards #22232B, borders #34353F, text #E6E6EE, secondary text #A3A4B0, accent #9FA8DA (indigo-200, used only for selection and primary buttons with dark text #131A4A on them). Meaning colours lighten for contrast: Hot #FF8A65, Warm #FFD54F, Cold #64B5F6, danger #EF9A9A, success #81C784. No glow, no gradients.
```

---

## Refinement prompts (one at a time)

- **Anti-generic:** "This looks like a template. Remove decorative cards, shadows and colour that don't carry meaning. Use plain lists with hairline dividers, one accent colour, and align everything to the 8 px grid."
- **Calmer:** "Make it quieter: fewer borders, more whitespace between sections (24 px), smaller section titles (16 px semibold), and only one filled button on the screen."
- **Density:** "This is a daily work tool. Tighten list rows to 64 px, keep 14 px titles and 12 px subtitles, and don't let any heading exceed 20 px."
- **Thumb reach:** "Move the primary action to the bottom of the screen or into the floating action button so it can be reached with one thumb."
- **Colour as meaning only:** "Use indigo only for primary actions and selection. Use red only for overdue/destructive, amber only for warnings, and the temperature colours only for lead temperature — always with an icon or word next to them."
- **Large text:** "Show this screen with the system font size at 200%. Nothing may be cut off or overlap; rows may wrap onto two lines."
- **Small phone:** "Adapt this screen to a 360×640 Android phone without truncating names, phone numbers or times."
- **States:** "Show this screen's loading state (one centered spinner), empty state (icon, title, one line, one button), and error state (message plus Retry)."

---

## Guardrails to repeat if Stitch drifts

- It is **one person's offline tool**. No login, sign-up, profile, team, sharing, cloud sync, analytics, pricing or upgrade screens.
- Lead Tracker **never places or records calls itself**: "Call" opens the phone's dialer; recordings come from Google Phone via Share.
- The app does **not** read the phone's call history; the Calls tab shows only calls logged in the app.
- Keep the 5 bottom tabs and their names: Dashboard, Leads, Calls, Follow-ups, Settings.
- Status and temperature are two separate things. Show both; never merge them into one label.
- No charts or graphs. Numbers are shown as numbers.
- Sample data must stay fictional and realistic (Indian names, +91 numbers, small businesses).

---

## Logo

The app logo lives in [`assets/branding/`](../../assets/branding/):

| File | Use |
|---|---|
| `logo_app_icon.png` | **Source of truth** — the refined icon (1600×1600). The Android launcher icon is generated from it |
| `icon_foreground.png`, `icon_monochrome.png` | Adaptive-icon layers, generated from the PNG by `tool/generate_icon_layers.dart` |
| `logo_app_icon.svg` | Vector copy of the icon (1024×1024, indigo background) |
| `logo_mark.svg` | The mark alone on a transparent background, for light surfaces |
| `logo_mark_mono.svg` | Single-colour white mark, for the notification icon and Android 13+ themed (monochrome) icons |
| `logo_lockup.svg` | Mark + "Lead Tracker" wordmark, horizontal |

**Concept:** a monogram **L** (for *Lead*) drawn as one thick rounded stroke, with a solid dot sitting in the open
top-right corner of the L — the lead you are tracking. The dot is the warm "hot lead" orange; everything else is the
app's indigo and white. It reads at 24 px, is not a common symbol (an earlier "dot + call arcs" idea looked exactly
like the RSS feed icon and was dropped), and uses only the UI's two colours.

| Token | Value |
|---|---|
| Icon background | `#3949AB`, corner radius 224 on 1024 |
| L stroke | white, 104 / 1024 wide, round caps and join; path (356, 288) → (356, 715.5) → (668, 715.5) |
| Dot | `#FF8A65` on indigo, `#F4511E` on white, radius 76 / 1024, centre (632, 368) |
| Wordmark | Inter SemiBold, `#1B1C22`, tight tracking |

In the app, `LeadTrackerLogo` (`lib/src/shared/components/lead_tracker_logo.dart`) draws the same geometry in code.

**Changing the icon:** replace `assets/branding/logo_app_icon.png`, then run:

```bash
fvm dart run tool/generate_icon_layers.dart
fvm dart run flutter_launcher_icons
```

The first command rebuilds the adaptive foreground/monochrome layers and the white status-bar icon
(`drawable-*/ic_notification.png`); the second writes the launcher resources. These are Android resources, so a new
icon ships in a **new release APK**, not a Shorebird patch.

If Stitch asks for a logo, describe it as: *"a minimal monogram: a thick rounded white letter L on an indigo #3949AB
rounded square, with a small solid orange circle in the empty top-right corner of the L; no other shapes, no text,
no gradient."*
