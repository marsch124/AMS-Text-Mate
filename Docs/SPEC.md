# AMS Text Mate — specification

Version 0.1, 2 December 2026. Native Mac app, Mac only. Written from the code.

## 1. Purpose

You mark text with the mouse in any app. A small list of buttons appears just above the marked text (below it when there is no room above). One click on a line acts on the marked text. The list shows only the buttons that fit the text.

A personal app, built from the owner's picks of 2 December 2026. It replaces the part of PopClip that he uses and runs beside it; both lists appear until PopClip is switched off. It is installed straight onto the Mac, not through TestFlight, because it needs the Accessibility permission.

## 2. How marking is noticed

- Mouse-up after a drag of more than 5 points (measured from the mouse-down point).
- A double-click (a word), a triple-click (a line), or a click with Shift held (click, then Shift-click).
- After the mouse-up the app waits a short moment, so the app in front can settle its marking: 0.09 s after a drag, 0.14 s after a double-click, triple-click or Shift-click. If a new mouse-down came in the meantime, nothing happens.
- Holding ⌘ at the mouse-up: the list stays away this one time.
- The list goes away on: a mouse click anywhere (left, right or other button), any key press, a scroll of more than 2 points, and a switch to another app.
- While the list shows, each line carries its number 1–9 at the right (fixed per button since 0.1.3, see below) (a small mark in the line's group colour; from 0.3.3 a capsule reading "⌃⌥3", before a circle with the bare number). Pressing Control + Option + 1–9 (main keys or number pad; from 0.3.3 — before, the plain key) picks that line exactly as a click does; Escape closes the list. The keys are taken as system hot keys only while the list is up (`NumberKeys`, Carbon `RegisterEventHotKey`, ids 100 = Escape, 101–109 = 1–9), so they never reach the app in front; they are released when the list hides. Only the numbers the list shows are taken. Lines past 9 have no number.
- Key ⌃ ⌥ T brings the list for the marked text, also when the text was marked with the keyboard. With nothing marked the Mac beeps.

## 3. How the marked text is read

In this order; the first that gives text wins:

1. **The Mac's accessibility (the focused element).** The app asks the app in front for its focused element and for the marked text and its range. A password field (secure text field) is never read, and the list stays away. Also away while the Mac's secure typing is on.
2. **Text markers.** Web views and some apps give the marked text through a "text marker range" instead; the same is tried.
3. **The web area above.** When the focus is a small thing inside a web page, up to 8 parents are tried for a web area that knows the marked text.
4. **A quick copy, the last way.** Only when the above found nothing and the kind of element makes it worth trying (not a password field; not a plain text field that says "nothing is marked"). The app presses ⌘C for the app in front, waits up to 0.3 s for the clipboard to change, reads the text, and puts the old clipboard back (all its items and kinds). Used, for example, in the page area of Pages.

Where the marked text sits (for placing the list) comes from the same reading. If the app does not say where the text is (Notion, Chrome, Obsidian, Claude, Spark), the list appears at the mouse pointer.

**Whether the place is for typing** (the blue buttons only show where you can type): a text field, text area or combo box, or an element where the marked text can be replaced.

**Electron and Chromium apps** keep their accessibility closed until asked. The app asks once per running app to open up (the "manual accessibility" switch; for Chromium browsers also the stronger "enhanced user interface" switch, never for other apps because it disturbs window movers). It takes effect from the next marking.

Every call to the Mac's accessibility has a time limit of 0.3 s, so a slow app never hangs the list.

**Where it cannot work:** apps that do not tell the Mac what is marked (Kindle, Apple Books, Adobe apps, another computer's screen in Jump Desktop).

**The proof of 2 December 2026** showed the list in all 13 of the owner's apps: Safari, Google Chrome, AMS Mail Companion, Spark Mail, Notes, Drafts, Obsidian, PARAGON, Claude, Pages, Microsoft Word, Notion and Messages.

## 4. The 15 buttons and their rules (26 buttons and keys P C T D U L W M R N from 0.2)

Buttons come in four colour groups; the list shows them in the user's order (Settings › Buttons), only those that are switched on and fit the text. Text that is empty or only spaces and lines gets no list.

Words used below: a "letter" is any letter; "one word" is text that, with spaces and line ends cut off, holds no space inside.

### Blue — Edit the text (only where you can type)

| Button | Shows when | Does |
|---|---|---|
| Paste plain | typing place, and the clipboard holds text | pastes the clipboard without fonts and colours |
| UPPER | typing place, text has a letter, and is not already all capitals | makes the text UPPER CASE in place |
| lower | typing place, text has a letter, and is not already all small | makes the text lower case in place |
| Sort lines | typing place, two or more lines that are not empty | sorts the lines A to Z |
| Spelling | typing place, one word, and the Mac's spell check says it is misspelled | shows suggestions in the list; a click replaces the word |

### Orange — Look it up

| Button | Shows when | Does |
|---|---|---|
| Search | always | opens a Google search for the text in the browser (the text made one line) |
| Open link | the text holds a web address (see 5.4) | opens each address found |
| Translate | the text has a letter | shows the translation in the list (English → Swedish, everything else → English; the app works out the language itself with the Mac's language recogniser, and for texts up to 25 letters with the Swedish and English spelling dictionaries; unknown language → "Language not recognised"; no answer after 8 s → "No translation"); a click copies it. Uses the Mac's own translation; the first time, the Mac may ask to download a language |
| Dictionary | one word made only of letters, hyphens and apostrophes (with at least one letter) | opens the Mac's Dictionary on the word |
| Reveal in Finder | the text looks like a path (5.5) and that file or folder exists | shows it in Finder |
| Lexicon (X, 0.3) | 1–4 words with a letter, at most 60 characters (quotes and end marks trimmed) | shows Wikipedia's short entry in the list (see "Lexicon (0.3)") |

### Green — Work it out

| Button | Shows when | Does |
|---|---|---|
| Calculate | the text is a sum (5.1) | the line shows "= 147"; a click copies the answer |
| Convert | the text is a number and a unit (5.2) | the line shows e.g. "26.5 lb"; a click copies it |
| In kronor | the text is an amount in a foreign currency (5.3) | the line shows the value, e.g. "869 kr"; a click copies it |

For all three the answer stands in the list at once, a click copies only the answer, and the marked text stays as it is. After a click that copies, the line shows a tick and "Copied" for a moment.

### Purple — Send it to

| Button | Shows when | Does |
|---|---|---|
| PARAGON | always | puts the text into PARAGON's Inbox as one line (`amspara://capture?text=…&target=inbox`) |
| Calendar | always | opens AMS Calendar Menu on "New event from text" (`amscalendarmenu://new?text=…`), e.g. "meet Karin on Thursday at 14:00"; needs AMS Calendar Menu 0.8 or newer |

Text put in these two addresses is percent-encoded (letters, digits and `- . _ ~` stay). For PARAGON and Search, all line ends and runs of spaces become one space; for Calendar the text is only trimmed.

The order of the buttons when nothing is changed (since 0.1.3, `freshOrder`): UPPER, lower, Search, Translate, Dictionary, PARAGON, Calendar, Paste plain, Spelling, Sort lines, Open link, Reveal in Finder, Calculate, Convert, In kronor — so the first nine get the keys 1–9. The order is a list that always holds each button once; a button added by a later version goes to the end.

## 5. Rules in detail

### 5.1 Calculate (`Calc.swift`)
- Signs: `+ - * / ^`, brackets, a percent sign after a number (divides by 100). Also × ÷ − – are read as * / - -.
- A space before exactly three digits is a thousands separator (1 000). Decimal point or comma, but only with a digit after it.
- It must hold at least one operator; a lone number is not a sum. Division by zero gives no answer.
- Dates and phone numbers are not sums: text made only of digits joined by "-" is refused when a group of two or more digits starts with 0 (08-123), or when it looks like a date (2026-12-02).
- The answer has up to 6 decimals, zeros at the end cut off.

### 5.2 Convert (`Units.swift`)
- Form: a number (decimal point or comma, may be negative), then a unit, spaces between allowed, capitals ignored.
- Pairs: kg ↔ lb (also kgs, kilo, kilos; lbs, pound, pounds), g ↔ oz, km ↔ mi (mile, miles), m ↔ ft (foot, feet, ′), cm ↔ in (inch, inches, ″), °C ↔ °F (c, f also), litres ↔ US gallons (l, liter, litre, liters, litres; gal, gallon, gallons), km/h (kmh, kph) ↔ mph.
- The answer has 1 decimal from 10 up, 2 below, zeros at the end cut off: 12 kg shows 26.5 lb.

### 5.3 In kronor (`Money.swift`, `Rates.swift`)
- Form: a symbol or code and an amount, or the amount and then the symbol or code. Symbols: € $ £ ¥ (and "kr"). Codes: EUR USD GBP JPY SEK NOK DKK CHF PLN CAD AUD (capitals not needed).
- An amount in SEK gets no button (it is already in kronor).
- Rates come from the European Central Bank, fetched once a day and kept on this Mac. Nothing about the user is sent.
- The answer: whole kronor from 100 up, with a space between thousands ("869 kr"); below 100 two decimals with a comma.

### 5.4 Open link (`Links.swift`)
- The text is split at spaces and line ends; each piece is looked at on its own. Brackets and quotes at the start and punctuation at the end are cut off.
- `http://` and `https://` addresses with a host count. Without them, the piece must look like a host: at least two parts joined by dots, letters, digits and hyphens only, a last part of 2 to 6 letters, and an optional port. Then `https://` is put in front.
- Not links: pieces holding "@" in the host (mail addresses), `mailto:`, and a bare name ending like a file (such as notes.pdf or run.sh) with nothing after it and no "www." at the start.
- Doubles are opened once.

### 5.5 Reveal in Finder (`Paths.swift`)
- The text (with outer quotes cut off) is one line and starts with `/` or `~/`. `~` is the home folder. It shows only when that file or folder exists.

### 5.6 Where the words live
- The button words, symbols and groups are kept in one place (`ButtonID.swift`).

## 6. Where it stays away

- In password fields, always. While the Mac's secure typing is on.
- In the apps on the list in Settings › Apps. To start with: Jump Desktop, Autodesk Fusion, Final Cut Pro, Motion. An app on the list is matched by its bundle identifier, or by its name (equal names; or, when both names are at least 6 letters long, one name holding the other).
- With the list switched off in Settings › General.
- Holding ⌘ while marking (this one time).

## 7. Settings and storage

- No Dock icon and no menu bar icon (`LSUIElement`). Opening "AMS Text Mate" again while it runs (for example with Alfred) shows Settings.
- Five pages: **General**, **Buttons**, **Apps**, **How it works**, **What's new**.
- **General:** the list on or off; the key (⌃ ⌥ T); Open at login (on from the first start); a permission line (green tick: the Mac allows it; orange triangle: not yet, with a button to the Mac's Accessibility page); the version; Quit.
- **Buttons:** each button with a switch (shows in the list or not) and a drag handle (three lines) to put them in the user's order; the four colour groups mark the buttons.
- **Apps:** add an app (chosen from the Mac) or remove one.
- **Permission:** System Settings › Privacy & Security › Accessibility › "AMS Text Mate" must be on. Without it the Mac does not tell which text is marked. The app asks again at the next start.
- Settings file: `~/Library/Application Support/AMS Text Mate/settings.json`. Reading is tolerant: a missing part falls back to its fresh value; a button name from a newer version is dropped, never an error. Fresh values: list on, all 15 buttons on in the order above (26 buttons from 0.2), the four apps above, Open at login on.
- Diary: `~/Library/Logs/AMS Text Mate/diary.log`. One line per marking: the time, the app, the way of marking (drag, double-click, triple-click, Shift-click, key), the way the text was read (accessibility, text marker, web area, copy), and whether the list appeared or why not. The marked text is never written.
- The app's own pictures for How it works are in `App/Resources/Guide/` as `<name>-day.png` and `<name>-night.png`; a missing picture simply does not show.

## 8. How it works (the guide)

Five parts (seven from 0.2: "Times and dates" `guide-times` and "More answers and buttons" `guide-more` come after "Answers in the list"), each one picture and a few one-sentence lines: The list (`guide-list`), Answers in the list (`guide-answers`), Buttons (`guide-buttons`), Apps where it stays away (`guide-apps`), Starting it and the permission (`guide-general`). Then "Signs in this app": blue, orange, green and purple symbols (what each group does), the answer line (a click copies), the tick with "Copied", the green tick and the orange triangle in Settings, the switch beside a button, and the three-line drag handle. A mark means one thing. The numbered circles are not used yet.

## 9. Tests

The rules live in the Core package and have data tests: `swift test --package-path Core` (seconds). They cover the fit rules, sums, units, money, links, paths, the outgoing addresses and the settings (including tolerant reading).

## 10. Install

`Tools/install.sh` copies the Release build from `build/Build/Products/Release/` to `~/Applications/AMS Text Mate.app`, quits a running copy first, opens the new one and checks that it runs. It is always signed with the same certificate, so the Mac keeps the Accessibility permission across installs.

## 11. Not in 0.1

- Press and hold for Paste (a pasting button that waits for a longer press).
- A list of websites where it stays away.
- A list of folders for the file buttons.
- The owner's own buttons.
- Left out by his choice: Copy, Paste, Cut, Drafts, Claude, Craft, Google Translate page, CamelCamelCamel.

## Changes in 0.1.1 (2 December 2026)
- Translate: direction rule `TranslateWay` (Core), never lets the Mac guess the language (its own "choose a language" window came up for short texts), 8-second limit.
- Keyboard marking: Shift + arrow keys (also Home, End, Page Up, Page Down), list appears 0.12 s after Shift is let go. Only accessibility is asked, never a copy. No place from the app → at the mouse pointer.

## Changes in 0.1.2 (2 December 2026)
- Number keys: lines numbered 1–9 at the right; press a number to pick, Escape closes. Taken only while the list is up. List width 184 → 204 pt. Demo hook `.demo.number <n>`.

## Changes in 0.1.4 (4 December 2026)
- Dictionary: `DCSCopyTextDefinition` (the Mac's own dictionaries) fills the line's answer, shown up to 320 characters + "…"; a click copies the whole meaning. No meaning → opens the Dictionary app (`dict://`) as before.
- Larger list: 244 pt wide (was 204), 14 pt text, rows min 26 pt. Translate of one word shows "word → translation" (copy = translation only). Swap button (`arrow.left.arrow.right`, id `bar.flip`) on the Translate answer: `BarController.translate(_:flipped:)` runs the way reversed; each press toggles.
- PARAGON: if com.schabbauer.AMSPara is not running, it is started without taking focus, and `amspara://capture` is opened 2.5 s after it appears (max 15 s wait); before, the link was sent at once and lost during start-up.
- Letter keys (`ButtonID.letter`): PARAGON P, Calendar C, Translate T, Dictionary D, UPPER U, lower L (keys P C T D U L W M R N from 0.2). Shown in the circle instead of the number (the line's number is then nil); Carbon hot keys ids 200+ (A = 200) taken only while the list is up, like the numbers. Other buttons keep `number(of:)` (Search 3, Paste plain 8, Spelling 9 in the first order). Demo hook `.demo.number` also takes a letter.
- Order lock (0.1.4): `TextMateSettings.orderLocked` (default true, saved in settings.json). Settings › Buttons has a switch "Lock the order"; while locked the drag handle is hidden and `onMove` is off. The list always follows the stored `order` (the user's own; untouched = `freshOrder`).
- Time zones (`ButtonID.worldClock`, key W, group work out, symbol `globe`, last in `freshOrder`): `WorldClock.parse` takes a time (`15:00`, `15.30`, `3 pm`, `3:30pm`, `kl 15:00`; a bare number is not a time) with an optional place or zone name from `WorldClock.cities` (17 places, aliases such as EST, PST, CET, NYC; from 0.1.5 also zone words such as Pacific, see Changes in 0.1.5); only a place = the time now there. No time zone given = the Mac's own. `convert` answers one line per ticked city (`settings.clockCities`, default Stockholm; the marked place itself is skipped; a head line shows the marked time), with +Nd/−Nd when the day differs. Not shown when no ticked city remains.
- More column: the list holds 5 lines in its first column (8 in build 11) (`BarModel.firstColumn`); further lines sit in a second column to the right (same width), opened by "More" at the foot (id `bar.more`) and closed by "Less"; open from the start whenever there is a second column (`expanded = lines.count > firstColumn`); "Less" closes it for that list only. Keys of all lines work whether or not the column is open.
- UPPER/lower fit any text with a letter, also when the place is not editable (`Fit`); there `act` copies the result ("Copied") instead of pasting it back. Paste plain, Sort lines and Spelling stay editable-only.
- Settings gear: a small `gearshape` (11 pt, grey, darker on hover, help "Settings", id `bar.gear`) in a foot row at the bottom right of the list. A click hides the list and opens the Settings window (`SettingsWindowController.show`). It has no number and is not part of the buttons.

## Changes in 0.1.3 (2 December 2026)
- Fixed numbers: a button's number = its place among the switched-on buttons in the user's order (`TextMateSettings.number(of:)`), 1–9; past the ninth none. Lines with gaps are fine (only the shown numbers are taken as keys). Spelling suggestions are numbered 1…n by place.
- First order (`freshOrder`): UPPER, lower, Search, Translate, Dictionary, PARAGON, Calendar, Paste plain, Spelling, Sort lines, Open link, Reveal in Finder, Calculate, Convert, In kronor.
- Flash: a number-key pick lights the line at 40 % of its colour for 0.25 s, then acts.
- Settings › Buttons shows each number in a circle of the group colour.
- Fixed: `Fit.buttons` now keeps the order of `enabled` (the user's order); before it always used the built-in order.

## Changes in 0.1.5 (7 December 2026)
- Fault fixed: marking "6 p.m. Pacific" gave no Time zones line, because only short codes (PST, PT, EST …) and city names (Los Angeles, New York …) were understood.
- Zone words: `WorldClock.zone(named:withTime:)` (called from `WorldClock.parse`) now also takes a zone word after or before a time. The words live in `WorldClock.timeWords`: Pacific → Los Angeles, Eastern → New York, Central → Chicago, Mountain → Denver, Central European → Stockholm, Eastern European → Helsinki, British → London, Swedish → Stockholm. They need a time (`withTime`): the word "Pacific" marked alone brings nothing. City names and short codes still work alone (only a place = the time now there).
- Endings ignored after the place: "Time", "Standard Time", "Daylight Time", "local time", Swedish "tid" ("6 p.m. Pacific Time", "3 pm Eastern Standard Time", "15:00 svensk tid").
- Filler words (`WorldClock.fillers`: at, in, on, kl, klockan, today, tomorrow, tonight, idag, imorgon, ikväll, the weekday names in English and Swedish) are dropped at either end of the place by `WorldClock.cleanPlace`, word by word, after each word lost its edge punctuation (`,.;:–—-`): "at 6 p.m. Pacific", "6 p.m. in New York", "Tuesday, 6 p.m. Pacific", "6 p.m. Pacific on Tuesday". A time with nothing but fillers left is a time without a place (the Mac's own zone): "at 6 pm", "klockan 18:00".
- Guards against ordinary text: fillers are dropped only next to a time (`cleanPlace(_:dropFillers:)`; "in Los Angeles" marked alone is no place, "Los Angeles" is); a time written with a dot and no am/pm that has only filler words beside it is no time ("on 12.50", "Today 2.50"; "15.30" alone and "klockan 18.30" still are — "klockan" is part of the time pattern like "kl").
- Endings (`WorldClock.tails`, one is dropped): standard time, daylight time, summer time, local time, time, tid, standard, daylight.
- Round brackets (`WorldClock.splitBrackets`): the words outside decide; what stands inside counts only when nothing is left outside. "6 p.m. Pacific Time (PT)" → Pacific; "6 pm (PT)" → PT; "hello (PT) 6 pm" → nothing.
- Settings › General hint: `Mark a time like "3 pm EST", "6 p.m. Pacific" or "15:00 New York"; …`.
- Known limits, not built: two times or a range in one marking ("9 a.m.–5 p.m. ET", "6 p.m. PT / 9 p.m. ET"), offsets ("3 pm UTC+2"), a date in the marking; the day is always today in the marked place, so a time in a week after a clock change can be one hour off; a number with a short code still counts ("3.50 in LA"). (Both solved in 0.1.6.)
- Test: `WorldClockTests.testZoneWords`.
- A marking over a line break (time at the end of one line, place at the start of the next) is read as one piece.
- Longest marking read as a time: 60 letters (was 40).
- Example, Stockholm ticked, in winter: "6 p.m. Pacific" → "18:00 Los Angeles" and "03:00 Stockholm +1d".

## Changes in 0.1.6 (7 December 2026)
- Time zones reads a date in the marking. Before, the day was always today in the marked place.
- Dates understood: "December 7", "Dec 7", "December 7, 2026", "7 December", "7 Dec 2026"; Swedish month names ("7 december", "3 maj"; table `WorldClock.months`); "2026-12-07"; the words today / tomorrow / tonight (Swedish idag / imorgon / i morgon / ikväll); a weekday alone ("Tuesday 6 p.m. Pacific" = the next Tuesday; today counts if it is a Tuesday).
- Not understood: dates written only with numbers and a slash or dot, such as 7/12 or 12/7 (they can mean two different days).
- Code: `WorldClock.DayRef` with cases `ymd(year:month:day:)`, `offset(days)`, `weekday(n)`. `WorldClock.takeDate` finds the date and takes it out of the text before the time is read; the result is kept in `Parsed.day`. `convert` builds the moment on that day in the marked place's calendar, so the summer or winter time of that date applies in both places.
- With a date, every answer line starts with weekday and date instead of "+1d". Example, Stockholm ticked: "December 7, 6 p.m. Pacific" → "Mon 7 Dec 18:00 Los Angeles" and "Tue 8 Dec 03:00 Stockholm".
- Summer or winter time of that date: before, today's was used, so a time in a week after a clock change could be one hour off. Example (2025, America already on summer time, Sweden not yet): "20 March 3 pm Eastern" → "Thu 20 Mar 15:00 New York" and "Thu 20 Mar 20:00 Stockholm" (5 hours apart instead of the usual 6).
- No year written: this year; if that day lies more than 180 days back, next year.
- Longest marking read as a time: 80 letters (was 60).
- Without a date nothing changes: "6 p.m. Pacific" still shows "18:00 Los Angeles" and "03:00 Stockholm +1d".
- Test: `WorldClockTests.testDates`.
- Guard kept from 0.1.5: a time written with a dot and no am/pm is no time when only a day word stands beside it ("Today 2.50", "Monday 10.30" stay prices); beside a written date it is a time ("7 december 18.30"). The date and time patterns are built once (`static let`), not on every marking.
- Year when none is written (`WorldClock.resolve`), final rule: of last year, this year and next year, the first such day that lies no more than 90 days back ("December 29" read on 15 January = last month's; "June 30" read on 15 January = the coming one). This replaces any "180 days" wording above.
- Short weekday names count like the long ones, as day and as filler: mon, tue, tues, wed, thu, thur, thurs, fri, sat, sun, mån, tis, ons, tors, fre, lör, sön ("Wed, Dec 9 6 pm PT", "Fri 6 pm PT").
- What the list shows: `convert(…, shortDay: true)` = weekday only ("Mon 18:00 Los Angeles" / "Tue 03:00 Stockholm"), because the full form wrapped onto two lines in the list's column (about 23 letters wide). A click copies the full form from `convert(…)` ("Mon 7 Dec 18:00 Los Angeles" / "Tue 8 Dec 03:00 Stockholm") through `line.copyText` (`BarController.lines`).
- Known limits, not built: a range ("7 Dec 18:00-19:00 PT"), "2026-12-07T18:00", number-only dates ("12/07/2026"); on a clock-change night the first line shows the hour as written even when that hour does not exist there ("2:30 am" on the spring night).

## Changes in 0.2 (7 December 2026)
Build 17. 26 buttons in all (before 16) and keys P C T D U L W M R N (before P C T D U L W). New `ButtonID` cases: `dateInfo, addUp, percent, vat, count` (green), `tidy` (blue), `map, parcel, speak` (orange), `newMail` (purple). They are appended to `freshOrder` and, for an existing settings file, to the end of the user's stored order (second column); Settings › Buttons switches each on or off. `ButtonID.letter`: `map` M, `speak` R, `newMail` N.

### Time zones (`WorldClock.swift`, key W)
- Calendar in your own time: `WorldClock.localEvent(text, now:, local:)` gives `(text, label)` when the marked time names a place whose offset at that moment differs from the Mac's: text "Event 8 Dec 03:00" (a from–to time: "Event 8 Dec 03:00-04:00"), label "Tue 03:00". `BarController.lines` sets the Calendar line's word to "Calendar · Tue 03:00" and `BarLine.sendText` to the text; `act` sends `line.sendText ?? r.text` to `Outgoing.calendar` (AMS Calendar Menu 0.8+). Without another place nothing changes (the marked words go as they are). Before: the marked words went as they were, so "December 7, 6 p.m. Pacific" landed at 18:00.
- Time left: `WorldClock.timeLeft(text)` / `left(from:to:)`: under 1 min "now"; under 60 min "N min"; under 48 h "N h" or "N h M min"; else "N days"; "in …" ahead, "… ago" behind. Shown as `BarLine.note` (small grey line under the answer, not copied). Nil for a place alone or no time. `convert(…, timeLeft: true)` can append it as a last line.
- From–to times: `WorldClock.parseRange` (inside `parse`). Forms: "9 a.m.–5 p.m. ET", "9–5 pm ET", "09:00-17:00 New York", "kl 14.00-15.30", "9:00 am to 5:00 pm". "9–5 pm" = 9 in the morning to 5 in the afternoon (am/pm on the end only: the start takes the end's half of the day unless it would then come after the end, so "2–4 pm" is 14:00–16:00 and "9–5 pm" is 09:00–17:00; an end before the start without am/pm of its own is the afternoon when the start says am/pm). `Parsed.endHour/endMinute` hold the end; an end before the start is taken as the next day (`moments`). Answer "09:00–17:00 New York" / "15:00–23:00 Stockholm".
- Offsets: `WorldClock.takeOffset` takes "UTC+2", "GMT-5", "UTC+5:30" out of the text and gives a zone with a fixed offset plus `Parsed.label` ("UTC+2"), which the first answer line uses as its place name ("15:00 UTC+2").
- `WorldClock.moments(p, now:, local:)` works out the start (and end) as real moments in the marked place; `convert`, `timeLeft` and `localEvent` all use it.

### New answers (green; a click copies)
- Date (`DateInfo.answer`): a date alone, nothing else (weekday and filler words may stand beside it). Written dates only (`takeDate` .ymd), max 60 characters. Two lines: "Sun 14 Mar 2027" and "in 97 days · week 10" (today / tomorrow / yesterday / "N days ago"; ISO week number). Year rule as in `WorldClock.resolve`.
- Add up (`LineSum.answer`): two or more non-empty lines, each with exactly one number (a currency word kr, sek, eur, usd, nok, dkk, gbp beside it is fine; other letters stuck to the number, dates and times are not). Shows "Sum 9 439", "Average 3 146.33" (2 decimals), "3 numbers"; a click copies the sum only. `Grouped.format` puts a space between thousands.
- Percent (`Percent.answer`): "15% of 240" = 36; "240 + 25%" = 300; "240 - 15%" = 204; Swedish "15 % av 240", "procent". Shows "= 36"; copies the number.
- VAT (`Vat.answer`): an amount in kronor ("1 250 kr", "1250:-", "SEK 1 250", "kronor"). 25 % both ways: "excl. VAT 1 000 kr" and "incl. VAT 1 562.5 kr" (2 decimals at most); a click copies both lines.
- Count (`TextCount.answer`): five or more words → "128 words · 742 letters". `Fit` also needs `letterWords >= 5`.

### New buttons
- Tidy up (blue, `Tidy.clean`): joins lines broken by a PDF copy, turns runs of spaces and tabs into one space, joins a word split with a hyphen at a line end (hyphen after a letter, next line starts in lower case); empty lines (paragraphs) and list lines ("-", "•", "*", "1.", "1)") stay. Nil when nothing would change. In a typing place it replaces the text; elsewhere a click copies the tidy text ("Copied"). Not offered for short lists (`Fit` `isList`: two or more lines of at most 3 words each) nor when the text is an Add up list.
- Map (orange, key M, `Address.find` / `Address.mapURL`): a street address of up to 4 lines (the Mac's address detector, or a rule for Swedish street endings such as gatan, vägen, torget; English street words; calle/avenida/plaza; strasse). Opens `https://maps.apple.com/?q=<address as one line>`.
- Track parcel (orange, `Parcel.find`): spaces cut, capitals. UPS `1Z` + 16 letters/digits → `https://www.ups.com/track?tracknum=<n>`; PostNord two letters + 9 digits + two letters (RR123456785SE), 18 digits, or `00` + 18 digits → `https://tracking.postnord.com/se/tracking?id=<n>`; DHL `JJD` or `JVGL` + at least 10 digits → `https://www.dhl.com/se-en/home/tracking.html?tracking-id=<n>`. The line is "Track · UPS" (carrier named).
- Read aloud (orange, key R, `App/Sources/Speaker.swift`): `AVSpeechSynthesizer`; the voice follows the text's language by `NLLanguageRecognizer` (the Mac's own language first, else the first voice of that language, else the standard voice). `Fit` shows it for three or more words with letters (`letterWords`), and for any marked text while `Context.speaking` is true (set from `Speaker.shared.isSpeaking` in `BarController`); then the line is "Stop reading" with symbol `stop.circle`, and a click stops.
- New mail (purple, key N, `MailAddress.find` / `MailAddress.newMailURL`): exactly one e-mail address in a text of up to 120 characters → `mailto:<address>`, opened in the Mac's standard mail app.

### Layout
- `BarLine.tight` (answers in columns: times, sums, VAT, Date, Count): each line stays on one line and shrinks a little (`BarPanel`) instead of wrapping. `BarLine.note`: the small grey line (time left). `BarLine.sendText`: the text a send button passes on (the Calendar line).
- `Fit` rules added: `letterWords` (words with at least one letter; a date or a price does not count) and `isList`, and the cases of the ten new buttons; Count and Read aloud use `letterWords`.

### Known limits
- DHL's link form could not be tried; New mail opens the standard mail app, not AMS Mail Companion (no link for it yet). None of the new buttons has been clicked on real marked text by the owner yet.

### Tests
`NumberAnswerTests` (Date, Add up, Percent, VAT, Count), `FinderTests` (Map, Track parcel, New mail), `NewButtonFitTests` (the fit rules of the new buttons), `WorldClockTests.testRangesOffsetsLeftEvent`, `testDateInfo`. 41 Core tests in all (`swift test --package-path Core`).
- After the review of 0.2 (same day, before the release):
  - `Tidy.clean(_:isWord:)`: nil for text with a tab, for multi-line text with a line that starts with two spaces (code, tables, indented text stay as they are) and above 20 000 characters; only runs of plain spaces are folded (a hard space stays); a hyphen at a line end is dropped only when `isWord(head + tail)` is true — the app passes the Mac's spelling check (`NSSpellChecker`), Core's default says no, so the hyphen stays.
  - `WorldClock.takeDate` tries "day month" before "month day", and "month day" does not match when a dash and a digit follow: "8 Dec 9-5 pm ET" is the 8th, 09:00–17:00.
  - `LineSum.answer`: at most 300 lines (a long column made every marking slow); its number pattern is built once.
  - Read aloud: a line shown as "Stop reading" only stops (`line.symbol == "stop.circle"`), also when the voice has just ended.
  - Known limits, not built: Add up also takes "Chapter 1 / Chapter 2" as numbers; any 18 digits (also with spaces) count as a PostNord number; a from–to time with the same start and end reads as 24 hours; with nothing marked there is no Stop for Read aloud (it ends by itself); DHL's link form was not tried (the site refused the test request).

## Changes in 0.2.1 (8 December 2026)
Build 18. The first line of How it works (id `guide-course`, guide colour) says "Course: learn it with a practice screen" and opens the course, https://claude.ai/artifact/EyZTGq9UgHwPJ7XdZYGHb4, in the browser. Nothing else changed.

## Always away (0.2.2)
- `TextMateSettings.alwaysAway` (bundle ids, lower case) is checked before the Stay away list: currently `com.schabbauer.amshandovermac`. Reason: a drag there draws; the ⌘C read made Hand Over copy and the restore swapped its marked picture back to the bare one (10 Dec 2026). Test: SettingsTests.

## Lexicon (0.3, 11 December 2026)
- Button `ButtonID.lexicon`, word "Lexicon", SF Symbol `books.vertical`, orange (look up), letter key X, added at the END of the order (new buttons always do; his order is kept).
- Fits (`Lexicon.fits`): after trimming spaces, quotes and . , : ; ! ? at the edges — 1 to 4 words, at least one letter, at most 60 characters.
- A click (or X) sets the line to "Looking up…" (busy), then asks Wikipedia's summary service `https://<lang>.wikipedia.org/api/rest_v1/page/summary/<Title_with_underscores>?redirect=true`, 4 s per try, User-Agent "AMS Text Mate (Mac)".
- Language: the Mac's language recogniser says Swedish, or the text holds å ä ö → sv first, then en; else en first, then sv.
- Answer (`Lexicon.parse`): the `extract`, shown up to 320 characters + "…"; grey note "Wikipedia (<lang>) · <article title>"; a click copies the whole extract. A `disambiguation` page or no extract counts as no answer.
- No answer in either language → Wikipedia's search page (`/w/index.php?search=`) in the first language opens in the browser and the list closes.
- Only the marked words go to Wikipedia. Diary lines: `lexicon | asked`, `entry shown | lang=`, `no single entry`.
- Known limits: needs the internet; the article is the one Wikipedia picks for the exact words (capital letters at the start are added by Wikipedia; "paris" finds Paris); no picture.
- Test: `testLexicon` (fits, URL, parse, disambiguation).

## Lexicon changes in 0.3.1 (11 December 2026)
- A click on the Lexicon answer opens the article (`content_urls.desktop.page`; none → Wikipedia search) in the browser and closes the list (`BarLine.link`, checked before the copy rule). It no longer copies.
- Grey note: "Click opens Wikipedia" (was "Wikipedia (<lang>) · <title>"). Non-tight answers show the note too.
- Picture: `thumbnail.source` (`Lexicon.Entry.picture`) is fetched after the words are shown (4 s limit, none = no picture) and drawn 36 × 36 pt, fill, corner 5, left of the answer (`BarLine.picture`, id `bar.lexicon.picture`).
- Diary: `entry shown | lang= | picture=true/false`.
- Size: the Lexicon answer is 11 pt light (other answers 14 pt medium), at most 4 lines, cut at 200 characters + "…" (was 320).

## Lexicon in Text Mate only (0.3.2, 11 December 2026)
- His report: "pets" (and another 7-letter word) opened the browser (diary: "no single entry, opened Wikipedia search"). Rule now: Lexicon never opens the browser by itself.
- Lookup order (all read by the app, 4 s per ask, 10 s in all): summary of the exact words in the first language, then the second; then Wikipedia's search API (`list=search`, `srlimit=3`, articles only) in the first language, then the second — each title's summary in turn, the first that is not a "may refer to" page wins. Nothing → the line says "Not in the lexicon" (busy off), list stays open.
- Grey note: "Click opens the article". "Open in browser" takes no keyboard focus.
- A click on the entry (or X again) closes the list and opens `LexiconWindow` (one window, reused; 520 × 600, resizable, min 380 × 320; title "Lexicon · <article>"): header picture 48 pt (or the books sign in orange) + title (title3 semibold, orange) + "Wikipedia (<lang>)"; the short entry at once, then the whole article (`prop=extracts&explaintext=1`, 6 s) split by `Lexicon.blocks` into headings (orange headline; empty sections dropped) and paragraphs (body, light). Text can be marked. Bottom: "Open in browser" link (small, only by choice), Copy (whole article; tick + "Copied"), Done (orange, full colour; Escape).
- No whole article in 6 s → the short entry stays and a grey line says "Only the short entry could be loaded."
- Diary: `entry shown | lang= | exact/search | picture=`, `nothing found`, `window opened`, `whole article shown | blocks=`, `whole article did not come`.
- Ids: `lexicon.article`, `lexicon.copy`, `lexicon.done`. Test: `testLexicon` (search, article, blocks).

## List keys need held keys (0.3.3, 29 December 2026)
Build 23. His report: "when I select a text and start typing C or P" a calendar event was made or PARAGON opened. Cause: while the list showed, the plain letter and number keys were taken as system hot keys, so the first letter typed over a marked text picked a line instead of replacing the text. His pick: "Hold Option for keys".
- Rule (`ListKeys`, Core; test `ListKeysTests`): a line's **letter** picks the line only with Option held and nothing else; a line's **number** only with Control + Option held and nothing else; Escape closes the list with nothing held. ⌘ or ⇧ held never belongs to the list. Everything else is typing: it reaches the app in front and closes the list (`MouseWatcher.key` → dismiss "key").
- Why numbers need Control too: his keyboard is Swedish - Pro, where Option + 2 4 7 8 9 type @ $ | [ ] — signs that are typed over a marked text (found by the second reviewer). Control + Option + a number types nothing anywhere and is used by none of his apps (their keys are ⌃⌥ + letters). Option + a letter types rare signs there (ç π † ∂ ü ﬁ Ω ‘ ’ ® ≈); that is accepted — typing one of those over a marked text while that button shows still picks the button.
- `NumberKeys.take` registers letters with `optionKey`, numbers with `controlKey | optionKey`, Escape with no held key; `taken` now says what each key code is (`ListKeys.Kind`). Ids unchanged (100 Escape, 101–109 numbers, 200… letters). Still taken only while the list is up, and only the keys the list shows.
- Applies to every key the list shows: the eleven letters (P, C, T, D, U, L, W, M, R, N, X), the numbers 1–9, and the numbered spelling suggestions. "X again" on a Lexicon entry is Option + X again.
- Look: the mark at the right of a line is a capsule reading "⌥C" / "⌃⌥3" (11 pt semibold, 5 pt side padding, at least 30 pt wide so the letter marks line up, 17 pt tall, the line's group colour; before: a 17 pt circle with the bare key). The same capsule in Settings › Buttons. Hover text: "Option + C picks this line". The note on Settings › Buttons says how to pick with the keyboard, and no longer claims "the first nine others have a number" (a number is the button's place among ALL switched-on buttons, so only letterless buttons within the first nine places have one).
- List width 244 → 264 pt per column (window 246 → 266), so one-line words such as "Language not recognised" still fit beside the wider mark.
- A key the list does NOT show is not taken: with Option it reaches the app in front as that app's own Option key and closes the list.
- Holding Option or Control alone does not close the list.
- Typing during the 0.25 s flash after a key pick closes the list and now also cancels the pick (`BarController.pick` checks the list is still up).
- How it works still says "press the letter or number" (guide updates are paused until 31 December 2026); to be brought up to date then, with the list pictures and "Signs in this app".

## Key marks beside the words, soft (0.3.4, 29 December 2026)
Build 24. His words on 0.3.3 with a picture of the list: "The shortcut should be closer to the text so that it is easier to locate" and "a bit more transparent or washed out — now it is too 'up your face'".
- Place: the key mark stands directly after the line's words (8 pt gap, the row's spacing), before the flexible space; the swap button of Translate stays at the far right. Before: after the flexible space, at the right edge. The marks therefore no longer form a column; the 30 pt minimum width of 0.3.3 is gone.
- Look: keys 11 pt medium in the line's group colour on a capsule filled with that colour at 15 % (`Palette.keyWash`), 5 pt side padding, 17 pt tall, never squeezed (`fixedSize`). Before: white semibold keys on the full colour.
- Settings › Buttons: the same mark, directly after the button's name (before: at the right, beside the switch).
- Meaning, keys and hover texts unchanged from 0.3.3. Column width stays 264 pt.
- Known: on a line that shows an answer of several lines (Lexicon, a long translation, Time zones) the mark stands after the widest line of the answer, on the first line's height, so it can still be near the right edge there. Orange and green keys on their wash are fainter by day than the old white-on-colour (about 3:1); his wish for a soft mark goes first.
- Seen: the list by day and by night (demo copy). Not seen: Settings › Buttons.

## Six new buttons and Search's letter (0.4, 29 December 2026)
Build 25. His picks from a tick list of 16 ideas: 1 YouTube, 2 Search gets key S, 3 Pictures, 5 Ask Claude, 9 Clean link, 10 Collect, 11 Other words. Not picked (do not offer again unless he asks): 4 Price check, 6 QR code, 7 Wrap, 8 List, 12 Seedboard, 13 CountDown, 14 Call, 15 Timer, 16 Pause for an hour.

| Button (`ButtonID`) | Word | SF Symbol | Group | Key | Shows when |
|---|---|---|---|---|---|
| `youtube` | YouTube | `play.rectangle` | look up (orange) | ⌥Y | the marking has a letter and is at most 100 letters on one line |
| `images` | Images | `photo` | look up | ⌥I | same as YouTube |
| `askClaude` | Ask Claude | `bubble.left.and.text.bubble.right` | look up | ⌥A | the marking has a letter |
| `cleanLink` | Clean link | `scissors` | edit (blue) | place number, if any | the marking is exactly one http(s) link with at least one tracking part |
| `collect` | Collect | `plus.square.on.square` | edit | place number, if any | the clipboard holds plain text (`Context.canCollect`) |
| `otherWords` | Other words | `arrow.left.arrow.right.square` | edit | ⌥O | editable text, one plain word (letters, hyphen, apostrophe) |

- `search` now has the letter S (⌥S); its place number is no longer used (as with every lettered button). Letters: P C T D U L W M R N X S Y I A O (16; test `LetterKeyTests`).
- New buttons are appended to `ButtonID` and to `freshOrder`; an existing settings file gets them at the end of its order (`normalise`), switched on.
- YouTube: `https://www.youtube.com/results?search_query=…`; Images: `https://www.google.com/search?tbm=isch&q=…` (`Outgoing`; the marking on one line, spaces squeezed). Both open in the standard browser and close the list.
- Ask Claude: `claude://claude.ai/new?q=…` (the Claude desktop app's documented link: a new chat with the question box filled in, not sent). The marking is trimmed, line breaks kept, cut at 12 000 letters (`Outgoing.claudeLimit`; the link itself cuts at about 14 000). When no app on the Mac takes the link (`NSWorkspace.urlForApplication(toOpen:)`), the line reads "Claude app not found" and the list stays.
- Clean link (`CleanLink.clean`): removes query parts named `utm_*`, fbclid, gclid, gclsrc, dclid, gbraid, wbraid, msclkid, yclid, ttclid, twclid, li_fat_id, mc_cid, mc_eid, igshid, igsh, _hsenc, _hsmi, hsCtaTracking, mkt_tok, vero_id, vero_conv, oly_anon_id, oly_enc_id, s_cid, cmpid, ref_src, ref_url, srsltid, trk, spm (any case), and `si` only on youtube.com, youtu.be and spotify.com. The marked text itself is cut, never rebuilt (no re-encoding): every other part, its order and exact signs (Swedish letters, +, empty parts), the part after #, the spaces and line breaks round the link and a sentence's last signs after it (. , ) ; : ! ? ] > quotes) stay. Nothing to remove, more than one link, or no http(s) at the start = the button does not show. Editable text: the cleaned marking replaces the marking; read-only: the link alone, without the spaces and signs round it, is copied ("Copied").
- Collect (`Collect.joined`): clipboard text without its trailing line breaks + a line break + the trimmed marking; the line shows "Copied" and the list closes after 0.8 s like every copy. The same piece again (the clipboard is it, or ends with it on its own line) is not added twice. Shows and acts only when the clipboard holds plain text (`BarController.collectable`): not with a copied file (type file URL — it would become its name) or a picture alone (TIFF or PNG without RTF or HTML beside it; Excel, Word and Numbers add a picture to every text copy, that is fine) and not with what a password manager marked concealed or transient (`org.nspasteboard.ConcealedType` / `TransientType`). Styled text becomes plain text. Checked again at the click; if the clipboard changed meanwhile the line reads "Nothing copied to add to".
- Other words (`OtherWords`): asks `https://api.datamuse.com/words?rel_syn=<word, lower case>&max=12` (Datamuse, free, no account, English, WordNet synonyms), 4 s at most for the whole answer (own short-lived session, nothing kept on disk), User-Agent "AMS Text Mate (Mac)". The line says "Looking up…", then the list is swapped for up to 5 words (one column) (never the asked word, no doubles, a capital first letter when the marked word had one), numbered 1…n like spelling suggestions (⌃⌥1…); a click replaces the marked word. No words, no internet, or a word of another language: "No other words found". An answer that arrives after the list was closed or changed, or after another line was picked on it (a translation, the lexicon), is dropped; a second press on the line while it is looking up does nothing. A swapped word keeps the spaces and line breaks the marking had round it (`Transform.keepingEdges`; spelling suggestions too, from this version). Only the one marked word leaves the Mac.
- Tests: `NewButtonsTests` (links, Clean link, Collect, Other words, when each shows); `testFit`, `LetterKeyTests`, `LockedOrderTests` brought up to date.
- Not updated: How it works and "Signs in this app" (paused until 31 December 2026).

## 0.4.1 (26), 1 January 2027 — search in the list of cities
- Settings › General, "Time zones: show the time in": the tick-box grid of the 17 cities (`settings.city.<name>`) is replaced by `SearchPickButton` "Choose cities…" (`settings.cities`, several, list order as `WorldClock.cities`) and a line with the chosen cities (`settings.cities.shown`). `App/Sources/SearchPick.swift` is copied unchanged from AMS-Claude-Rules. A newly ticked city goes last (`WorldClock.toggled`), as before. While the list is open, esc closes only the list and ↩ / ⌘S do not save the window.
- Tests: `Tests/Pick` (scheme "AMS Text Mate Tests", no window), Core `CityPickTests`, `Tests/Screen` (scheme "AMS Text Mate Screens"; run only when the Mac is free).
