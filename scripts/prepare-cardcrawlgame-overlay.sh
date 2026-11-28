#!/bin/bash
# Rebuild payload/jar/com/megacrit/cardcrawl/core/CardCrawlGame.class from the
# unmodified Steam jar.
#
# The upstream HiDPI build recompiled this class from decompiled source. That
# removed its LocalVariableTable and shifted every source line number, so
# ModTheSpire patches that bind a named local fail; BaseMod's CustomRewardLoad
# reads the loop variable "i" and aborts with:
#     javassist.CannotCompileException: [source error] no such field: i
#
# Instrument window and screen-shake calls in the original class so
# ModTheSpire keeps the game's source line numbers and local variables.
#
# Usage: scripts/prepare-cardcrawlgame-overlay.sh <original desktop-1.0.jar>
# JAVASSIST_JAR may point at any jar bundling javassist (defaults to the
# Steam Workshop ModTheSpire.jar).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ORIGINAL_JAR="${1:-}"
MTS_JAR="${JAVASSIST_JAR:-$HOME/Library/Application Support/Steam/steamapps/workshop/content/646570/1605060445/ModTheSpire.jar}"
JAVAC="${JAVAC:-javac}"
JAVA="${JAVA:-java}"

[ -n "$ORIGINAL_JAR" ] || {
  echo "usage: $0 <original desktop-1.0.jar>" >&2
  exit 2
}
[ -f "$ORIGINAL_JAR" ] || { echo "missing jar: $ORIGINAL_JAR" >&2; exit 1; }
[ -f "$MTS_JAR" ] || { echo "missing javassist jar: $MTS_JAR" >&2; exit 1; }
command -v "$JAVAC" >/dev/null 2>&1 || { echo "javac not found: $JAVAC" >&2; exit 1; }

WORK="$(mktemp -d "${TMPDIR:-/tmp}/sts-cardcrawlgame.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT INT TERM HUP
mkdir -p "$WORK/classes" "$WORK/out"
"$ROOT/scripts/prepare-hidpi-viewport.sh" "$ORIGINAL_JAR"

cat > "$WORK/PrepareGameViewport.java" <<'JAVA'
import javassist.CannotCompileException;
import javassist.ClassPool;
import javassist.CtClass;
import javassist.CtMethod;
import javassist.expr.ExprEditor;
import javassist.expr.MethodCall;

public final class PrepareGameViewport {
    public static void main(String[] args) throws Exception {
        ClassPool pool = new ClassPool(true);
        pool.appendClassPath(args[0]);
        pool.appendClassPath(args[1]);
        CtClass cc = pool.get("com.megacrit.cardcrawl.core.CardCrawlGame");
        CtMethod resize = cc.getDeclaredMethod("resize",
                new CtClass[] { CtClass.intType, CtClass.intType });
        resize.insertBefore(
                "com.megacrit.cardcrawl.desktop.StsDisplay.onWindowResize($1, $2);");

        String viewport = "com.megacrit.cardcrawl.desktop.StsViewport";
        String settings = "com.megacrit.cardcrawl.core.Settings.";
        cc.getDeclaredMethod("create").insertAfter(
                "viewport = new " + viewport + "((float)" + settings + "WIDTH," +
                " (float)" + settings + "HEIGHT, this.camera);");

        int[] hooks = new int[3];
        cc.getDeclaredMethod("update").instrument(new ExprEditor() {
            @Override
            public void edit(MethodCall call) throws CannotCompileException {
                if (call.getClassName().equals("com.megacrit.cardcrawl.helpers.ScreenShake")
                        && call.getMethodName().equals("update")) {
                    call.replace("{ if ($1 instanceof " + viewport + ")" +
                            " ((" + viewport + ") $1).updateScreenShake($0);" +
                            " else $proceed($$); }");
                    hooks[0]++;
                }
            }
        });
        cc.getDeclaredMethod("render").instrument(new ExprEditor() {
            @Override
            public void edit(MethodCall call) throws CannotCompileException {
                String owner = call.getClassName();
                if ((owner.equals("com.badlogic.gdx.graphics.g2d.SpriteBatch")
                            || owner.equals("com.badlogic.gdx.graphics.g2d.PolygonSpriteBatch"))
                        && call.getMethodName().equals("setProjectionMatrix")) {
                    call.replace("{ if (viewport instanceof " + viewport + ")" +
                            " $1 = ((" + viewport + ") viewport).renderProjection($1);" +
                            " $proceed($$); }");
                    hooks[1]++;
                } else if (owner.equals("com.megacrit.cardcrawl.core.GameCursor")
                        && call.getMethodName().equals("render")) {
                    call.replace("{ if (viewport instanceof " + viewport + " &&" +
                            " ((" + viewport + ") viewport).isShaking())" +
                            " $1.setProjectionMatrix(this.camera.combined);" +
                            " $proceed($$); }");
                    hooks[2]++;
                }
            }
        });
        if (hooks[0] != 1 || hooks[1] != 2 || hooks[2] != 1) {
            throw new IllegalStateException("unexpected number of screen-shake, render, or cursor hooks");
        }
        cc.writeFile(args[2]);
    }
}
JAVA

"$JAVAC" -cp "$MTS_JAR" -d "$WORK/classes" "$WORK/PrepareGameViewport.java"
"$JAVA" -cp "$WORK/classes:$MTS_JAR" PrepareGameViewport \
  "$ORIGINAL_JAR" "$ROOT/payload/jar" "$WORK/out"

TARGET="$ROOT/payload/jar/com/megacrit/cardcrawl/core/CardCrawlGame.class"
cp -p "$WORK/out/com/megacrit/cardcrawl/core/CardCrawlGame.class" "$TARGET"

# The upstream tree also emitted recompiled copies of helper classes that are
# instruction-identical to the Steam originals. Shipping them only removes
# debug metadata, so leave the originals in the game jar untouched. The list is
# shared with tests/test-overlay-debug-info.py.
while IFS= read -r helper; do
  case "$helper" in ''|'#'*) continue ;; esac
  [ ! -e "$ROOT/payload/jar/$helper" ] || rm "$ROOT/payload/jar/$helper"
done < "$ROOT/overlay-drop.txt"

python3 "$ROOT/tests/test-overlay-debug-info.py"
shasum -a 256 "$TARGET"
