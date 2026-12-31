#!/usr/bin/env bash
# The full test round of a build (bug-kit docs/ops/deploying.md, "Tested before it is offered"): what this Mac can check
# without a person. BugKit's build watcher offers the build of the same commit when this exits 0, tries again after 75
# (a lock stayed busy) and refuses it on anything else. A part that passes only the second time holds nothing back: it
# is noted as flaky, to be repaired.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
notes=${TEST_RELEASE_NOTES:-/dev/stdout}
failed=0

part() { # <name> <command…>
  local name=$1 status try
  shift
  for try in first second; do
    "$@"
    status=$?
    case $status in
      0)
        [ "$try" = first ] || echo "flaky: $name" >>"$notes"
        return
        ;;
      # A part that failed twice has decided the round, whatever the Mac has room for now.
      75) exit $((failed ? 1 : 75)) ;;
    esac
    echo "test-release: $name failed ($status) on the $try try" >&2
  done
  echo "failed: $name" >>"$notes"
  failed=1
}

echo "skipped: the open window, its keys, the chime and the notification (a person's check: just run)" >>"$notes"
part "host tests" just test
# Signed ad hoc, so the round needs no key, and beside build/LCD Timer.app, which /Applications may link to
# (`just live-install`): the update helper would never replace an ad hoc copy there.
part "the app builds and draws every face" just app="build/LCD Timer Test Round.app" identity=- snapshots
exit "$failed"
