import javassist.CannotCompileException;
import javassist.ClassPool;
import javassist.CtClass;
import javassist.CtMethod;
import javassist.expr.ExprEditor;
import javassist.expr.FieldAccess;
import javassist.expr.MethodCall;

public final class PrepareAdvanceKey {
    private static final String BUTTONS = "com.megacrit.cardcrawl.ui.buttons.";
    private static final String EVENTS = "com.megacrit.cardcrawl.events.";
    private static final String KEY = "com.megacrit.cardcrawl.desktop.StsAdvanceKey.";
    private static final String SCREEN = "com.megacrit.cardcrawl.dungeons.AbstractDungeon.CurrentScreen.";
    private static final String CONTROLLER = "com.megacrit.cardcrawl.helpers.controller.CInputAction";

    public static void main(String[] args) throws Exception {
        ClassPool pool = new ClassPool(true);
        pool.appendClassPath(args[0]);
        pool.appendClassPath(args[1]);
        String output = args[2];

        addAlternative(pool, output, BUTTONS + "ProceedButton", CONTROLLER, KEY + "proceed()");
        addAlternative(pool, output, BUTTONS + "SkipCardButton",
                "com.megacrit.cardcrawl.helpers.input.InputAction", KEY + "take(" + SCREEN + "CARD_REWARD)");
        addAlternative(pool, output, "com.megacrit.cardcrawl.map.DungeonMap", CONTROLLER,
                KEY + "take(" + SCREEN + "MAP)");

        addConfirmation(pool, output, "ConfirmButton", "CARD_REWARD");
        addConfirmation(pool, output, "GridSelectConfirmButton", "GRID");
        addConfirmation(pool, output, "CardSelectConfirmButton", "HAND_SELECT");

        addEventExit(pool, output, "RoomEventDialog", "show && !this.isMoving");
        addEventExit(pool, output, "GenericEventDialog", "show && this.animateTimer == 0.0f");

        CtClass node = pool.get("com.megacrit.cardcrawl.map.MapRoomNode");
        int[] reads = {0};
        node.getDeclaredMethod("update").instrument(new ExprEditor() {
            @Override
            public void edit(FieldAccess field) throws CannotCompileException {
                if (field.isReader() && field.getFieldName().equals("clicked")
                        && field.getClassName().equals("com.megacrit.cardcrawl.screens.DungeonMapScreen")) {
                    field.replace("{ $_ = $proceed() ||" +
                            " ((!com.megacrit.cardcrawl.dungeons.AbstractDungeon.firstRoomChosen" +
                            " || this.animWaitTimer <= 0.0f) && " + KEY + "take(" + SCREEN + "MAP)); }");
                    reads[0]++;
                }
            }
        });
        requireHooks(node, reads[0], 2);
        node.writeFile(output);
    }

    private static void addAlternative(ClassPool pool, String output, String name,
                                       String inputClass, String keyCheck) throws Exception {
        CtClass button = pool.get(name);
        int[] hooks = {0};
        button.getDeclaredMethod("update").instrument(new ExprEditor() {
            @Override
            public void edit(MethodCall call) throws CannotCompileException {
                if (call.getClassName().equals(inputClass) && call.getMethodName().equals("isJustPressed")) {
                    call.replace("{ $_ = $proceed($$) || " + keyCheck + "; }");
                    hooks[0]++;
                }
            }
        });
        requireHooks(button, hooks[0], 1);
        button.writeFile(output);
    }

    private static void addConfirmation(ClassPool pool, String output, String name, String screen) throws Exception {
        CtClass button = pool.get(BUTTONS + name);
        button.getDeclaredMethod("update").insertAfter(
                "{ if (!this.isHidden && !this.isDisabled && !this.hb.clicked && " + KEY +
                "take(" + SCREEN + screen + ")) this.hb.clicked = true; }");
        button.writeFile(output);
    }

    private static void addEventExit(ClassPool pool, String output, String name, String visible) throws Exception {
        CtClass dialog = pool.get(EVENTS + name);
        CtMethod update = dialog.getDeclaredMethod("update");
        int[] hooks = {0};
        update.instrument(new ExprEditor() {
            @Override
            public void edit(MethodCall call) throws CannotCompileException {
                if (call.getClassName().equals(BUTTONS + "LargeDialogOptionButton")
                        && call.getMethodName().equals("update")) {
                    call.replace("{ $proceed($$); if ($1 == 1 && " + visible
                            + " && waitForInput) " + KEY + "finishEvent($0); }");
                    hooks[0]++;
                }
            }
        });
        requireHooks(dialog, hooks[0], 1);
        dialog.writeFile(output);
    }

    private static void requireHooks(CtClass cls, int actual, int expected) {
        if (actual != expected) throw new IllegalStateException("unexpected hook count for " + cls.getName());
    }
}
