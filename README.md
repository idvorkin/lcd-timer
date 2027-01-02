# LCD Timer

A countdown for the Mac that looks like a gym's wall clock: glowing seven-segment digits with the unlit segments
faintly there, drawn rather than typed, as big as the window.

![Paused: amber PAUSEd over the frozen red time](docs/screenshots/paused.png)

- **Keyboard first.** Type `5` `0` `0` and Return for five minutes. Space pauses and resumes, Escape resets,
  Return with nothing typed runs the last time again.
- **Colour says the state.** White idle, red running, amber *PAUSEd*, red *donE* with a chime and a notification.
- **Stays out of the way.** ⌘P pins it on top of every window and Space, over a slightly translucent panel;
  ⌃⌘F makes the Mac a wall clock; close the window and the time left stays in the menu bar.
- **Lock me out.** L starts the countdown with every screen greyed out until zero. Escape asks "Are you
  sure?" with a line about what the minutes are for; Y gives up.
- **Updates itself.** A newer build in Applications shows *Restart to update*, never during a countdown.
- **One Build entry.** *Build N* (⌘U) in the app menu and the menu bar menu shows this build, a newer one, what's new
  and the details.
- **Always right.** The countdown keeps its end time, so sleep and a hidden window never make it drift.

![The translucent panel over other content](docs/screenshots/over-content.png)

## Build

Use the Command Line Tools and [`just`](https://github.com/casey/just) in a Git checkout with the full commit history.

```sh
just test         # host tests
just run          # builds "build/LCD Timer.app" and opens it
just install      # copies the app into /Applications
just live-install # links /Applications to the build, so each `just app` is what opens
just test-release # the test round that decides whether a build is offered
just ota          # packages this commit's signed app for the build watcher; sends nothing
```

By default, `just app` signs with the Mac's Apple Development identity. The update helper requires both builds
to be signed by the same team. For a local run without a signing identity, use `LCD_TIMER_IDENTITY=- just run`
to sign ad hoc. The helper skips ad hoc builds.

The spec is the [user stories](docs/stories/README.md); agent rules are in [AGENTS.md](AGENTS.md). The LED look
is ported from the Gym Timer in [context-grabber](https://github.com/idvorkin/context-grabber).
