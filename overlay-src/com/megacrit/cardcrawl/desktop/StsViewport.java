package com.megacrit.cardcrawl.desktop;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Camera;
import com.badlogic.gdx.math.Matrix4;
import com.badlogic.gdx.utils.viewport.FitViewport;
import com.megacrit.cardcrawl.core.Settings;
import com.megacrit.cardcrawl.helpers.ScreenShake;

/** Keeps the game's startup canvas while filling the macOS drawable. */
public final class StsViewport extends FitViewport {
    private final Matrix4 shakeProjection = new Matrix4();
    private boolean readingShake;
    private int shakeX;
    private int shakeY;

    public StsViewport(float worldWidth, float worldHeight, Camera camera) {
        super(worldWidth, worldHeight, camera);
    }

    @Override
    public void apply(boolean centerCamera) {
        update(Gdx.graphics.getWidth(), Gdx.graphics.getHeight(), centerCamera);
    }

    @Override
    public void update(int screenWidth, int screenHeight, boolean centerCamera) {
        if (readingShake) {
            shakeX = screenWidth - Settings.M_W;
            shakeY = screenHeight - Settings.M_H;
            return;
        }
        setScreenBounds(0, 0, Math.max(1, screenWidth), Math.max(1, screenHeight));
        super.apply(centerCamera);
    }

    public void updateScreenShake(ScreenShake shake) {
        shakeX = 0;
        shakeY = 0;
        readingShake = true;
        try {
            shake.update(this);
        } finally {
            readingShake = false;
        }
    }

    public Matrix4 renderProjection(Matrix4 projection) {
        if (!isShaking()) return projection;
        shakeProjection.set(projection);
        // Match the old effect's center displacement without scaling the
        // scene or changing the viewport and camera used for input.
        shakeProjection.val[Matrix4.M03] += (float) shakeX / Gdx.graphics.getWidth();
        shakeProjection.val[Matrix4.M13] += (float) shakeY / Gdx.graphics.getHeight();
        return shakeProjection;
    }

    public boolean isShaking() {
        return shakeX != 0 || shakeY != 0;
    }
}
