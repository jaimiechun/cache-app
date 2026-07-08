# RainCheck ☔️

**Never lose a "we should totally…" again.**

RainCheck catches the plans people make in chat — restaurants, movies, books,
trips, concerts — and turns them into shared, living lists with the people
they were made with. A *rain check* is literally a deferred plan with someone
you care about; this app is where those live instead of dying in the scroll.

## How capture works

iOS and Android intentionally prevent apps from reading other apps' messages,
so RainCheck captures through three App Store–safe channels:

1. **Share extension** (the hero flow): long-press a message in iMessage /
   Instagram / WhatsApp → Share → RainCheck. The on-device parser extracts the
   plan ("we should try that ramen place" → 🍜 *New ramen place on 5th*) and
   one tap files it to the right list.
2. **Smart paste**: copy a message, open RainCheck, and a suggestion banner
   offers to turn it into a plan. Uses `UIPasteboard.detectPatterns`, so the
   clipboard is never read until the user explicitly accepts.
3. **Quick add**: type or paste anything; the parse preview updates live.

All parsing is deterministic, on-device heuristics (`RainCheckKit`). No
message text ever leaves the phone except through CloudKit's end-to-end
infrastructure when the user shares a list.

## Architecture

| Layer | Choice | Why |
|---|---|---|
| Parsing | `RainCheckKit` Swift package, zero dependencies | Testable without Xcode (`swift run raincheck-parse --selftest`), shared verbatim by app + extension |
| Persistence | Core Data, programmatic model, App Group store | Share extension writes to the same store; model is code-reviewable |
| Sync + sharing | `NSPersistentCloudKitContainer` + `CKShare` | Collaborative lists with **no server and no signup** — the invitee taps an iMessage link and both people edit the same list. (SwiftData was ruled out: it has no CKShare support as of iOS 17/18.) |
| UI | SwiftUI, iOS 17 | Serif "keepsake" design language; person-first lists ("With Maya"), completed plans become *Memories* |

```
RainCheckKit/      Swift package: PlanParser + PlanCategory + CLI self-tests
Shared/            Compiled into BOTH targets: Core Data stack, design system
RainCheck/         App target: home, list detail, plan detail, quick add,
                   clipboard watcher, CloudKit share sheet, onboarding
ShareExtension/    Share sheet target: capture UI
project.yml        XcodeGen spec (the .xcodeproj is generated, disposable)
```

## Getting started

Requires **Xcode 15.2+** (macOS 14.2 supports up to 15.2; the App Store copy
works). This machine currently has only Command Line Tools.

```bash
# 1. Install Xcode from the App Store, then point the toolchain at it:
sudo xcode-select -s /Applications/Xcode.app

# 2. Generate the project (already done once; re-run after adding files):
brew install xcodegen   # already installed
xcodegen generate

# 3. Open and run:
open RainCheck.xcodeproj
```

In Xcode: select the `RainCheck` scheme → any iPhone simulator → **Run**.
The app seeds demo lists on first launch and works fully offline.

**To test the share extension:** run the `ShareExtension` scheme, choose an
app to host it (e.g. Safari), share some text, and pick RainCheck.

**To enable iCloud sync + shared lists** (device or simulator signed into
iCloud): set `DEVELOPMENT_TEAM` in `project.yml`, re-run `xcodegen generate`,
and Xcode will provision the App Group + iCloud container automatically. If
you change the bundle-id prefix, update `appGroupID` / `cloudContainerID` in
`Shared/Persistence/PersistenceController.swift` to match. Without
entitlements the app silently falls back to a local-only store.

## Verifying the parser (works today, no Xcode needed)

```bash
cd RainCheckKit
swift run raincheck-parse --selftest              # 18-case acceptance suite
swift run raincheck-parse "let's book flights to Tokyo!!"
# → ✈️ [travel] "Tokyo" (confidence 90%, trigger: let's)
```

The same suite exists as XCTests (`RainCheckKit/Tests`) for Xcode's test
navigator.

## Roadmap

- [ ] Screenshot import: OCR a conversation screenshot (Vision framework), run
      `parseAll`, capture several plans at once
- [ ] Nudges: "You and Maya have had *Lucali* on the list for 2 months — this
      Saturday is free"
- [ ] Android companion (the data model is already server-syncable via CloudKit
      web services, but a cross-platform backend would be the honest path)
- [ ] LLM-assisted parsing behind the same `PlanParser` interface for messy
      multi-message context
