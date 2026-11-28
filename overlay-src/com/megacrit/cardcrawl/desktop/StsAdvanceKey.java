package com.megacrit.cardcrawl.desktop;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.Input;
import com.megacrit.cardcrawl.core.CardCrawlGame;
import com.megacrit.cardcrawl.dungeons.AbstractDungeon;
import com.megacrit.cardcrawl.dungeons.AbstractDungeon.CurrentScreen;
import com.megacrit.cardcrawl.rooms.AbstractRoom.RoomPhase;
import com.megacrit.cardcrawl.rooms.EventRoom;
import com.megacrit.cardcrawl.ui.buttons.LargeDialogOptionButton;
import java.lang.reflect.Field;
import java.util.Collection;

public final class StsAdvanceKey {
    private static long consumedFrame = Long.MIN_VALUE;
    private static final Field textReceivers = findBaseModTextReceivers();

    private StsAdvanceKey() {}

    public static boolean take(CurrentScreen screen) {
        if (AbstractDungeon.screen != screen || CardCrawlGame.isPopupOpen
                || !Gdx.input.isKeyJustPressed(Input.Keys.E)) return false;
        long frame = Gdx.graphics.getFrameId();
        if (consumedFrame == frame || hasModifier() || textInputActive()) return false;
        consumedFrame = frame;
        return true;
    }

    public static boolean proceed() {
        if (AbstractDungeon.screen == CurrentScreen.COMBAT_REWARD) {
            return take(CurrentScreen.COMBAT_REWARD);
        }
        return AbstractDungeon.screen == CurrentScreen.NONE && AbstractDungeon.currMapNode != null
                && AbstractDungeon.getCurrRoom().phase == RoomPhase.COMPLETE && take(CurrentScreen.NONE);
    }

    public static void finishEvent(LargeDialogOptionButton button) {
        if (!button.pressed && !button.isDisabled && isExitLabel(button.msg)
                && AbstractDungeon.currMapNode != null && AbstractDungeon.getCurrRoom() instanceof EventRoom
                && AbstractDungeon.getCurrRoom().phase == RoomPhase.EVENT && take(CurrentScreen.NONE)) {
            button.pressed = true;
        }
    }

    private static boolean isExitLabel(String text) {
        return "[离开]".equals(text) || "[繼續]".equals(text) || "[離開]".equals(text)
                || "[继续]".equals(text) || "[Leave]".equalsIgnoreCase(text)
                || "[Continue]".equalsIgnoreCase(text);
    }

    private static boolean hasModifier() {
        return Gdx.input.isKeyPressed(Input.Keys.CONTROL_LEFT) || Gdx.input.isKeyPressed(Input.Keys.CONTROL_RIGHT)
                || Gdx.input.isKeyPressed(Input.Keys.ALT_LEFT) || Gdx.input.isKeyPressed(Input.Keys.ALT_RIGHT)
                || Gdx.input.isKeyPressed(Input.Keys.SYM);
    }

    private static Field findBaseModTextReceivers() {
        try {
            Class<?> input = Class.forName(
                    "basemod.patches.com.megacrit.cardcrawl.helpers.input.ScrollInputProcessor.TextInput",
                    false, StsAdvanceKey.class.getClassLoader());
            Field receivers = input.getDeclaredField("receivers");
            receivers.setAccessible(true);
            return receivers;
        } catch (ReflectiveOperationException | LinkageError e) {
            return null;
        }
    }

    private static boolean textInputActive() {
        if (textReceivers == null) return false;
        try {
            return !((Collection<?>) textReceivers.get(null)).isEmpty();
        } catch (IllegalAccessException e) {
            return false;
        }
    }
}
