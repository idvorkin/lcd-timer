app := "build/LCD Timer.app"
installed := "/Applications/" + file_name(app)

# The shared Mac update replaces the app only with one signed by the same team. On a Mac without that identity,
# `LCD_TIMER_IDENTITY=- just run` signs ad hoc.
identity := env("LCD_TIMER_IDENTITY", "Apple Development")

# BugKit's scripts folder: ~/gits/bug-kit when there is one, else the package checkout that `swift build` made.
bugkit_scripts := ".build/checkouts/bug-kit/scripts/bugkit-scripts.sh --min 2 --checkout .build/checkouts/bug-kit"

# Shared entry points across Igor's native repos: just build, test, install, run.
alias build := app

default:
    @just --list

# Host tests (seconds): TimerCore's, then what `just ota` and `just test-release` answer the build watcher.
test:
    swift test
    python3 -B -m unittest -q scripts/test_release_recipes.py

# The Linux rung, on a Linux box (scripts/test-linux.sh says what it needs): TimerCore's tests run on Linux, then the
# app cross-built for macOS with a Darwin Swift SDK, compiled and never run.
test-linux:
    scripts/test-linux.sh

# Reformat every Swift file in place with swift-format (config: .swift-format).
fmt:
    swift format -i -r -p Sources Tests Package.swift

# Fail on anything swift-format would change, then on SwiftLint findings (config: .swiftlint.yml).
lint:
    swift format lint -r -s -p Sources Tests Package.swift
    # Homebrew SwiftLint looks for sourcekitd only inside Xcode; point it at whichever toolchain is selected.
    TOOLCHAIN_DIR="$(dirname "$(dirname "$(dirname "$(xcrun --find swift)")")")" swiftlint lint --strict --quiet

# Build a release binary and wrap it into a signed app bundle (notifications need the bundle).
app:
    swift build -c release
    rm -rf "{{app}}"
    mkdir -p "{{app}}/Contents/MacOS" "{{app}}/Contents/Resources"
    cp "$(swift build -c release --show-bin-path)/LCDTimer" "{{app}}/Contents/MacOS/"
    cp Support/Info.plist "{{app}}/Contents/"
    rm -rf build/AppIcon.iconset
    "{{app}}/Contents/MacOS/LCDTimer" --icon build/AppIcon.iconset
    iconutil -c icns build/AppIcon.iconset -o "{{app}}/Contents/Resources/AppIcon.icns"
    env -u CURRENT_PROJECT_VERSION -u STAMP_BUILD_NUMBER_OPTIONAL "$({{bugkit_scripts}})/stamp-build-number.sh" "{{app}}/Contents/Info.plist" .
    # Untracked files count as dirty too: SwiftPM compiles a new source file before git knows it.
    commit=$(git rev-parse HEAD) && changes=$(git status --porcelain --untracked-files=normal) && plutil -replace BugKitCommit -string "$commit${changes:+-dirty}" "{{app}}/Contents/Info.plist"
    "$({{bugkit_scripts}})/whats-new.sh" "{{app}}/Contents/Resources/whats-new.json" --base-url "https://github.com/idvorkin/lcd-timer/blob/main/docs/stories/"
    # One signing at a time on this Mac, shared with the other apps' builds.
    mkdir -p "$HOME/tmp/agent/locks"
    lockf -k -t 900 "$HOME/tmp/agent/locks/xcode-signing.lock" codesign --force --timestamp=none --sign "{{identity}}" "{{app}}"

# Build the app and open it: the second rung.
run: app
    -pkill -x LCDTimer
    open "{{app}}"

# Copy the app into /Applications: a snapshot that later builds leave alone.
install: app
    rm -rf "{{installed}}"
    cp -R "{{app}}" "{{installed}}"

# Symlink /Applications to this checkout's build, so each `just app` is what Spotlight and the Dock open.
# The link dangles while the disk holding this checkout is unmounted.
live-install: app
    rm -rf "{{installed}}"
    ln -s "{{justfile_directory()}}/{{app}}" "{{installed}}"

# Render every face and the menu bar pill to build/snapshots/*.png (no screen-recording permission needed).
snapshots: app
    rm -rf build/snapshots
    "{{app}}/Contents/MacOS/LCDTimer" --snapshots build/snapshots
    ls build/snapshots

# BugKit's build watcher (scripts/ota-watch.sh) runs the next two for each new commit on main (story 016). `ota` sends
# nothing itself: the watcher reads its "ota-package:" line, sends the file to the Cockpit to be held, and has it offered
# only when `test-release` passed on the same commit. Exits: 65 the checkout has changes of its own; 75 the signing lock
# stayed busy.

# This commit's signed app as a package for the build watcher; sends nothing.
ota:
    #!/usr/bin/env bash
    set -euo pipefail
    commit=$(git rev-parse HEAD)
    unchanged() {
      [ "$(git rev-parse HEAD)" = "$commit" ] && [ -z "$(git status --porcelain --untracked-files=normal)" ] || {
        echo "ota: the checkout has changes of its own, or moved during the build; no package" >&2
        exit 65
      }
    }
    unchanged
    just app
    unchanged
    . "$({{bugkit_scripts}})/release-common.sh"
    file=lcd-timer-${commit:0:8}
    [ "$(release_channel . "$commit")" = main ] || file=$file-branch
    mkdir -p build/ota
    # The watcher may still need to send an earlier package again.
    rm -f "build/ota/$file.zip"
    ditto -c -k --keepParent "{{app}}" "build/ota/$file.zip"
    echo "ota-package: $file.zip at $PWD/build/ota/$file.zip"

# A build's full test round, which decides whether it is offered: the host tests, then the app built and its faces drawn.
test-release:
    scripts/test-release.sh

# Stream the app's log (start, toggle, reset, wake, done).
logs:
    log stream --predicate 'subsystem == "com.idvorkin.lcdtimer"' --level info
