#!/bin/bash
# Rebuild the viewport overlay against the Steam game's libGDX classes.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GAME_JAR="${1:-}"
JAVAC="${JAVAC:-javac}"
JAVA="${JAVA:-java}"
VIEWPORT=com/megacrit/cardcrawl/desktop/StsViewport

[ "$#" -eq 1 ] && [ -f "$GAME_JAR" ] || {
  echo "usage: $0 <game desktop-1.0.jar>" >&2
  exit 2
}
[ -d "$ROOT/payload/jar" ] || { echo 'payload/jar is missing' >&2; exit 1; }
GAME_JAR="$(cd "$(dirname "$GAME_JAR")" && pwd)/$(basename "$GAME_JAR")"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/sts-hidpi-viewport.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
"$JAVAC" --release 8 -cp "$GAME_JAR" -d "$WORK" "$ROOT/overlay-src/$VIEWPORT.java"
"$JAVAC" --release 8 -cp "$WORK:$GAME_JAR" -d "$WORK" "$ROOT/tests/RetinaShakeTest.java"
(cd "$WORK" && "$JAVA" -cp "$WORK:$GAME_JAR" RetinaShakeTest)
install -m 644 "$WORK/$VIEWPORT.class" "$ROOT/payload/jar/$VIEWPORT.class"
