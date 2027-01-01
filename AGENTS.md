# Agent instructions: LCD Timer

macOS app (SwiftUI) that shows a countdown as a seven-segment LED display, the Gym Timer's look from
context-grabber on the Mac. `Sources/TimerCore/` is the platform-free module (glyphs, geometry, the countdown
state machine, the typed entry, the face); `Sources/LCDTimer/` is the app. A plain SwiftPM package: no Xcode
project.

## Build

| Command | What it does |
|---|---|
| `just test` | host tests, a few seconds: TimerCore's, then what `just ota` and `just test-release` answer the build watcher |
| `just test-linux` | on a Linux box: TimerCore's tests on Linux Swift, then the app cross-built for macOS (compiled, not run) |
| `just fmt` | reformats every Swift file with swift-format (`.swift-format`) |
| `just lint` | fails on unformatted code, then on SwiftLint findings (`.swiftlint.yml`, `brew install swiftlint`) |
| `just run` | release build, wrapped into `build/LCD Timer.app`, stamped with the commit count and commit, signed with the Mac's Apple Development identity, opened |
| `just install` | builds and copies the app into `/Applications` (a snapshot) |
| `just live-install` | builds and symlinks `/Applications/LCD Timer.app` to the build, so later builds are what opens |
| `just snapshots` | renders every face and the menu bar pill to `build/snapshots/*.png` |
| `just test-release` | the round that decides whether a build is offered (story 016): `just test`, then an ad hoc copy that must draw every snapshot; needs no key |
| `just ota` | the signed app of a clean commit, zipped for BugKit's build watcher, which holds it until `just test-release` passed; sends nothing |
| `just logs` | streams the app's log (start, toggle, reset, wake, done) |

- **Builds with the Command Line Tools, not Xcode.** The SDK's SwiftUI `@State` is a macro whose plugin ships
  only with Xcode, so the app does not use `@State`: the model is an `@Observable` class held by the `App`.
  Other SwiftUI macros would hit the same wall; check `swift build` after adding one.
- **Screenshots need Screen Recording permission**, which the terminal may not have. `just snapshots` renders
  the real views through `ImageRenderer` instead; look at those before claiming a visual change works.
- **No signing identity on this Mac?** `LCD_TIMER_IDENTITY=- just run` signs ad hoc. The shared Mac update replaces
  only an app signed by the same team, so never install such a copy.
- A "plugin for module … not found" error that appears after an interrupted build clears with `rm -rf .build`.

## Read these before working

| File | What it settles |
|---|---|
| [docs/stories/README.md](docs/stories/README.md) | the spec: user stories per journey, each with its status and commits |
| context-grabber `lib/gym/sevenSegment.ts`, `components/LedDisplay.tsx` | the glyph table and the geometry being ported |

## Rules

- **A change updates the user stories** (`docs/stories/`) **only when what Igor sees or does changes**, in the same
  commit or the next: a new capability gets a story in its journey (Cohn + Gherkin, `user-story` skill) with a
  `Status:` line naming its commit and where it was verified; a changed behaviour edits the story's acceptance criteria and adds
  its commit to the `Status:` line. Status lives only on the stories.
- **Test ladder**: host `just test` → `just snapshots` (the look) → `just run` (the app on the Mac, Igor's eye
  for windows, keys, sound and notifications). Verify on the cheapest rung that can see the change and say which
  rung you used. Anything with a clock takes an injected clock so it is tested on the host, never by waiting.
- **Drawn, not typed.** The digits are SwiftUI shapes from the glyph table; no LED font is bundled.
- **Instrument before theorizing.** For a symptom that only shows in the running app, add a log line, run, read
  it, then fix from evidence. Never ship a second guessed fix.
- **One commit per issue**, referencing it. Small related fixes may share one pull request. Never `git add -A`
  (`.build/`, `Build/` must stay untracked).
- **Beads never go to GitHub.** This repository is public; read the end of `.beads/config.yaml` before changing how
  they sync.
- **Keyboard first.** Every action has a key; the mouse is never required.
- **Shared practices for all apps live in idvorkin/bug-kit (README: Shared practices for every app).** A bug in
  BugKit code (dialog, dictation, store, crash capture, CloudKit, listener, What's new), or a practice that
  applies to every app, is filed on idvorkin/bug-kit and linked from here, never fixed in this repo.

## Pipeline (no-mistakes)

- **One pipeline run per train.** Finish the whole stack before the first push. Don't push while a run is in
  flight, unless review or test asked for that fix. Never restart the no-mistakes daemon or reboot while runs are
  active. Live checks (`just snapshots`, `just run`) happen once, in the driving session's build turn, and go in
  the PR body; the test step stays on the host (`test.instructions` in `.no-mistakes.yaml`).
- **Review ends by round 3.** Round 1: fix every error and warning together. Round 2: fix errors only and decide the
  info findings in one pass. Round 3: fix nothing; file everything it raised as issues and approve. An ask-user
  finding is never yours to approve: it goes to whoever started you.
