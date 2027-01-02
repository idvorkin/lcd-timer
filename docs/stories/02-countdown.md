# Running a countdown

Setting, starting, pausing and finishing a countdown from the keyboard.

Part of the [user stories](README.md); persona, format and the Status vocabulary are described there.

---

### User Story 004:

- **Summary:** Type a time like a microwave
- **Status:** implemented in 4de308b; verified on the host (entry, normalising; since 1cd57dd the key map: digits, Return, Delete, a modified digit left to the system; since 7a2084b the keypad, its Enter, and Caps Lock, also with SwiftUI's own key presses in a window never shown; since 4894aa5 ⌃C left to the system, in KeysTests); the keys reaching the window are Igor's check pending

#### Use Case:
- **As a** person who knows how long they want
- **I want to** type the digits and press Return
- **so that** setting a timer takes one second and no mouse

#### Acceptance Criteria:
- **Scenario:** Setting five minutes
- **Given:** the timer window is focused and idle
- **When:** I type `5`, `0`, `0` and press Return
- **Then:** the display fills from the right as I type (`00:05`, `00:50`, `05:00`) and Return starts a five-minute countdown

- **Scenario:** The keypad, or Caps Lock on
- **Given:** the timer window is focused and idle
- **When:** I type the digits on the keypad and press its Enter, or type them with Caps Lock on
- **Then:** they set and start the timer as the plain keys do; ⌘, ⌃, ⌥ or Shift held with a digit still leaves it to the system

- **Scenario:** Control-C, which types the same character as the keypad's Enter
- **Given:** the timer window is focused and idle
- **When:** I press ⌃C
- **Then:** the timer does not start; the key is left to the system

- **Scenario:** Starting again
- **Given:** a countdown has finished or was reset
- **When:** I press Return without typing
- **Then:** the last time I set starts again, also after the app was quit and reopened

- **Notes:** Backspace removes the last digit. Seconds typed past 59 are normalised when the countdown starts
  (`90` → `01:30`).
- **Issues:** none yet

---

### User Story 005:

- **Summary:** Start, pause, resume and reset from the keyboard
- **Status:** implemented in 4de308b; verified on the host (toggle, reset; since 1cd57dd Space and Escape in the key map); the keys reaching the window and the click are Igor's check pending

#### Use Case:
- **As a** person with their hands busy
- **I want to** control the timer with one key
- **so that** I never have to aim at a button

#### Acceptance Criteria:
- **Scenario:** Pausing mid-way
- **Given:** a countdown is running in the focused window
- **When:** I press Space, then Space again
- **Then:** the first press pauses it and shows *PAUSEd*, the second resumes it from the same time

- **Scenario:** Resetting
- **Given:** a countdown is running, paused or done
- **When:** I press Escape
- **Then:** the timer goes back to the time it was set to, idle and white

- **Notes:** A click anywhere on the digits does what Space does.
- **Issues:** none yet

---

### User Story 006:

- **Summary:** Time's up is impossible to miss
- **Status:** implemented in 4de308b; builds and launches on the Mac; the chime once at zero (not again, not after a pause or a reset) verified on the host with an injected clock since da605bf; a key at zero before the tick still chimes first since 0c97149 (host); the sound and the notification are Igor's check pending

#### Use Case:
- **As a** person who has stopped watching the timer
- **I want to** be told when it reaches zero, even if the window is behind others
- **so that** I don't overrun the set, the talk or the focus block

#### Acceptance Criteria:
- **Scenario:** Reaching zero with the window hidden
- **Given:** a countdown is running and the window is behind other windows
- **When:** it reaches zero
- **Then:** a chime plays once, the display reads *donE* in red, and a macOS notification says the timer is done; clicking it brings the window forward

- **Scenario:** A key at the very moment it reaches zero
- **Given:** a countdown has just reached zero and the display has not caught up yet
- **When:** I press Return, Space, L, Escape or a digit
- **Then:** the chime still plays once for that countdown before the key starts, locks, resets or types

- **Notes:** Counting up past zero to show how far over you are (for talks) is a candidate for a later story.
- **Issues:** lcd-9pd (a key between zero and the next tick skipped the chime; found by Codex on PR #8)

---

### User Story 007:

- **Summary:** The time stays right through sleep and a busy Mac (technical)
- **Status:** implemented in 4de308b; verified on the host with an injected clock; a real lid close is Igor's check pending.
  Idle costs nothing since dcc4c65 (host tests; on the Mac 2026-10-17, `ps`/`top` read 0.0% idle, paused and done,
  1.6–2.9% counting down, down from 13–18% idle); a 3 s countdown still read done at 3.02 s

#### Use Case:
- **As a** person whose Mac sleeps, or who hides the window for an hour
- **I want to** find the countdown exactly where the clock says it should be
- **so that** the timer is trusted without watching it

#### Acceptance Criteria:
- **Scenario:** The lid closes mid-countdown
- **Given:** a ten-minute countdown with six minutes left
- **When:** I close the lid for two minutes and open it again
- **Then:** the display shows four minutes left within a second of waking; had it run out while asleep, it reads *donE* and the notification is waiting

- **Scenario:** A timer left on screen all day
- **Given:** the timer is idle, paused or done, with its window open
- **When:** hours pass
- **Then:** it uses no CPU

- **Scenario:** A countdown redraws once a second
- **Given:** a countdown running with its window open
- **When:** a tenth of a second passes without the shown second changing
- **Then:** nothing is redrawn

- **Notes:** The countdown stores its end time and derives the display from the clock; the tick only notices zero and
  redraws. This state machine lives in the platform-free core and is tested on the host with an injected clock. The
  tick runs only while a countdown runs or the lock is up (`TimerSession.needsClock`), and the views move only when
  `TimerSession.display` changes.
- **Issues:** lcd-umw

---

### User Story 013:

- **Summary:** ? shows every key
- **Status:** implemented in 9f4934f, 7a247e8 (a click on the list over the corner buttons only dismisses it), a19350b (the ⌘U row) and bcd47a1 (⌘U opens the Build window); the list with ⌘U was rendered on the Mac with `--snapshots` at 480×200 and every row was readable; ? opening it and any key only putting it away verified on the host since 1cd57dd; the key reaching the window, the corner button and that click are Igor's check pending
- **Why:** "a ? to see the bindings, I don't see how to do it"

#### Use Case:
- **As a** person who forgot, or never learned, which key does what
- **I want to** press ? and see every key with what it does
- **so that** keyboard-first never means guessing

#### Acceptance Criteria:
- **Scenario:** Looking up the keys
- **Given:** the timer window is focused
- **When:** I press ?, or click the small ? in the window's top-right corner
- **Then:** the face is covered by the list of keys, amber keys beside what they do; the next key press or a click puts it away without doing anything else, and the countdown carries on underneath

- **Notes:** The list is `KeysHelp.bindings`; a new key adds its row there. `just snapshots` writes
  `keys-480x200.png`.
- **Issues:** none yet
