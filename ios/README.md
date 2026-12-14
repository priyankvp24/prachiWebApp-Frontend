# Prachi Pati — iPhone app

A native SwiftUI version of the website: **Home**, the Forest-style **Garden**
focus timer, in-depth focus **Stats**, the iCloud **Gallery**, and **More** (To-Do, Schedule, Links, and
forest import/export). It uses the same Render backend as the site.

Requirements: a Mac with **Xcode 16 or newer** and an iPhone on **iOS 17 or newer**.

## Install on an iPhone

1. Open `ios/PrachiPati.xcodeproj` in Xcode.
2. Click the **PrachiPati** project → **PrachiPati** target → **Signing & Capabilities**.
   - Tick **Automatically manage signing**.
   - **Team:** pick your Apple ID (Xcode → Settings → Accounts → **+** if it isn't listed).
   - If Xcode says the bundle identifier is taken, change `com.prachipati.garden`
     to something unique, e.g. `com.yourname.prachipati`.
3. Plug in the iPhone, unlock it, and tap **Trust** if asked.
4. On the iPhone, turn on **Settings → Privacy & Security → Developer Mode** (it restarts).
5. In Xcode, choose the iPhone in the device menu at the top, then press **Run** (⌘R).
6. The first time, the iPhone may block the app: go to **Settings → General → VPN &
   Device Management**, tap your Apple ID, then **Trust**.

Repeat steps 3–6 for the second iPhone.

### Free Apple ID vs. paid developer account

- **Free Apple ID:** the app stops opening after **7 days**. Plug the phone in and
  press Run again to renew; your trees are kept.
- **$99/year Apple Developer Program:** installs last a year, and you can share it
  through **TestFlight** (Product → Archive → Distribute App → TestFlight) so the
  other iPhone can install without being plugged into the Mac.

### Free, automatic renewal with AltStore (third-party)

AltStore re-signs the app over Wi-Fi so it doesn't expire after 7 days. It is
not made by Apple; see altstore.io for current instructions.

1. On the Mac, install **AltServer** from altstore.io and open it (it lives in
   the menu bar). Follow its prompts, including any Mail plug-in setup.
2. Plug in the iPhone, then AltServer menu → **Install AltStore** → choose the
   iPhone and sign in with your Apple ID. On the iPhone, trust your Apple ID
   in Settings → General → VPN & Device Management.
3. In Finder, select the iPhone and tick **Show this iPhone when on Wi-Fi**.
4. Build the app file: `./ios/scripts/make-ipa.sh` → `ios/build/PrachiPati.ipa`.
5. AirDrop the .ipa to the iPhone and save it to Files. In AltStore:
   **My Apps → +** → pick the file.
6. AltStore refreshes the app in the background whenever the iPhone and the
   Mac (awake, AltServer running) are on the same Wi-Fi.

Notes: AltStore and the app each use one of a free Apple ID's 3 app slots.
AltStore may install the app as a separate copy from the Xcode one, so export
the forest first (More → Export forest), delete the Xcode copy, install via
AltStore, then import.

## How the Garden works on iPhone

- Turn the ring to pick 5–120 minutes, then **Plant**.
- **The tree only dies if she leaves the app.** The phone going to sleep
  (auto-lock) or being locked with the side button never kills it. When she
  unlocks, she lands straight back in the Garden with the tree still growing.
  Two separate lock signals are checked, so a sleeping phone isn't mistaken
  for leaving.
- Switching to another app or the home screen shows a notification, and she has
  **5 seconds** to come back before the tree withers. Locking the phone *after*
  switching away doesn't save it.
- If iOS closes the app while the phone is locked (it sometimes does to save
  memory), reopening it resumes the same tree. If the time ran out meanwhile,
  the tree is planted.
- When the time is up you get a notification, the oak is planted, and the
  backend's "tree planted" notification fires, the same as on the website.
- The **Stats** tab turns those trees into focus statistics: total focus time
  vs the previous period, completion rate, streaks, average and longest
  sessions, focus by time of day and weekday, session lengths, a 12-week
  completion trend, an 18-week consistency calendar, and all-time records.
  Every chart has a **Data** button that shows the numbers as a table.
- **Manual entries:** tap the clock to type exact minutes, or use **Log a past
  session** (Garden, or More) to add time studied without the timer, with its
  date, start, length, area, discipline and kind of study. Logged trees are
  marked as manual, can be deleted from their detail sheet, and don't send
  the backend notifications.
- **Come-back reminders:** every 8 hours she stays out of the app (up to 5
  days), a gentle notification: exam countdown, streak, an NBEO area that
  needs attention, or checklist progress. Ones that would land 10 PM–8 AM
  move to 8:30 AM. Opening the app clears them. Off switch: More → Reminders.
- Trees are saved on the phone. To bring over trees grown on the website, use
  **More → Import from website**.

The lock-screen check relies on an iOS signal Apple doesn't document. That's
fine for personal installs, but it could be flagged in an App Store review.

## NBEO board prep

- **Part I ABS follows NBEO's official content matrix (April 30, 2026):**
  the 17 condition areas in their two groups (Refractive Status / Sensory /
  Oculomotor, 122 items; Normal Health / Disease / Trauma, 228 items), each
  with its item range, and the five disciplines with their percentages.
  Source: `ios/PrachiPati/Study/NBEOBlueprint.swift`.
- Before planting, choose the area, the discipline (only the ones NBEO tests
  for that area) and how you're studying.
- Each area grows its own kind of tree (18 species; change them in the study
  plan). Untagged sessions grow oaks.
- The study plan can set weekly goals from NBEO's item weights.
- **Topic checklist:** all 266 lettered topics from NBEO's Part I ABS
  condition-based content outline, by area and discipline section. Tap a topic
  to mark it reviewed, again for mastered (Study plan → Topic checklist).
  Source: `ios/PrachiPati/Study/NBEOOutline.swift`.
- Stats → Board prep compares your share of study time per area and per
  discipline with NBEO's share of the exam, and flags areas below range.
- Part II, TMOD and Part III still use starter lists until their official
  outlines are added.

## Project layout

```
ios/
  PrachiPati.xcodeproj      Xcode project (folders are synced; new files are picked up)
  PrachiPati/
    App/        App entry point and tab bar
    Garden/     Focus dial, tree art, forest + daily views, session model
    Home/       Portrait, emoji strip, rotating photo grid
    Stats/      Focus statistics: calculations (FocusStats) and charts (StatsView)
    Gallery/    iCloud shared album: connect, refresh, browse
    More/       To-Do / Schedule / Links placeholders, forest import/export, clear data
    Study/      NBEO blueprint, study plan, subject picker
    Shared/     Theme, API client, full-screen photo viewer
    Assets.xcassets
```

The backend URL is in `Shared/API.swift` (`API.baseURL`).
