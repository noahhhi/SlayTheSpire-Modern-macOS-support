package com.megacrit.cardcrawl.desktop;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Camera;
import com.badlogic.gdx.utils.viewport.FitViewport;

/** Keeps the game's startup canvas while filling the macOS drawable. */
public final class StsViewport extends FitViewport {
    public StsViewport(float worldWidth, float worldHeight, Camera camera) {
        super(worldWidth, worldHeight, camera);
    }

    @Override
    public void apply(boolean centerCamera) {
        update(Gdx.graphics.getWidth(), Gdx.graphics.getHeight(), centerCamera);
    }

    @Override
    public void update(int screenWidth, int screenHeight, boolean centerCamera) {
        // Viewport.apply converts logical coordinates to backing pixels via
        // HdpiUtils. ScreenShake passes logical dimensions with a small offset.
        setScreenBounds(0, 0, Math.max(1, screenWidth), Math.max(1, screenHeight));
        super.apply(centerCamera);
    }
}
