#!/bin/bash
# Build the E shortcut overlays from the original Steam classes.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GAME_JAR="${1:?supply the original Steam desktop-1.0.jar}"
MTS_JAR="${JAVASSIST_JAR:-$HOME/Library/Application Support/Steam/steamapps/workshop/content/646570/1605060445/ModTheSpire.jar}"
JAVAC="${JAVAC:-javac}"
JAVA="${JAVA:-java}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/sts-advance-key.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/tool" "$WORK/overlay"

"$JAVAC" --release 8 -cp "$GAME_JAR" -d "$WORK/overlay" \
  "$ROOT/overlay-src/com/megacrit/cardcrawl/desktop/StsAdvanceKey.java"
"$JAVAC" -cp "$MTS_JAR" -d "$WORK/tool" "$ROOT/overlay-src/PrepareAdvanceKey.java"
"$JAVA" -cp "$WORK/tool:$MTS_JAR" PrepareAdvanceKey "$GAME_JAR" "$WORK/overlay" "$WORK/overlay"
cp -R "$WORK/overlay/." "$ROOT/payload/jar/"
