import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.Graphics;
import com.badlogic.gdx.graphics.Camera;
import com.badlogic.gdx.graphics.GL20;
import com.badlogic.gdx.math.Matrix4;
import com.badlogic.gdx.utils.viewport.FitViewport;
import com.megacrit.cardcrawl.core.Settings;
import com.megacrit.cardcrawl.desktop.StsViewport;
import com.megacrit.cardcrawl.helpers.ScreenShake;
import java.lang.reflect.Proxy;
import java.util.Arrays;

public final class RetinaShakeTest {
    private static final int WIDTH = 1470;
    private static final int HEIGHT = 923;

    private static void check(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }

    public static void main(String[] args) {
        int[] backing = {WIDTH * 2, HEIGHT * 2};
        Gdx.graphics = (Graphics) Proxy.newProxyInstance(Graphics.class.getClassLoader(),
                new Class<?>[]{Graphics.class}, (proxy, method, inputs) -> {
                    switch (method.getName()) {
                        case "getWidth": return WIDTH;
                        case "getHeight": return HEIGHT;
                        case "getBackBufferWidth": return backing[0];
                        case "getBackBufferHeight": return backing[1];
                        default: throw new AssertionError(method);
                    }
                });
        int[] glViewport = new int[4];
        Gdx.gl = (GL20) Proxy.newProxyInstance(GL20.class.getClassLoader(),
                new Class<?>[]{GL20.class}, (proxy, method, inputs) -> {
                    check(method.getName().equals("glViewport"), "unexpected GL call");
                    for (int i = 0; i < glViewport.length; i++) glViewport[i] = (Integer) inputs[i];
                    return null;
                });
        Settings.M_W = WIDTH;
        Settings.M_H = HEIGHT;
        Camera camera = new Camera() {
            @Override public void update() {}
            @Override public void update(boolean updateFrustum) {}
        };
        StsViewport viewport = new StsViewport(WIDTH, HEIGHT, camera);
        viewport.apply();
        check(Arrays.equals(glViewport, new int[]{0, 0, WIDTH * 2, HEIGHT * 2}), "Retina viewport");

        viewport.updateScreenShake(new ScreenShake() {
            @Override public void update(FitViewport activeViewport) {
                activeViewport.update(WIDTH - 12, HEIGHT + 18);
            }
        });
        check(Arrays.equals(glViewport, new int[]{0, 0, WIDTH * 2, HEIGHT * 2}), "shake changed the viewport");
        check(viewport.getScreenWidth() == WIDTH && viewport.getScreenHeight() == HEIGHT,
                "shake changed the logical viewport");
        Matrix4 projection = viewport.renderProjection(camera.combined);
        check(projection.val[Matrix4.M03] == -12f / WIDTH && projection.val[Matrix4.M13] == 18f / HEIGHT,
                "shake must translate on both axes");
        for (int i = 0; i < projection.val.length; i++) {
            if (i != Matrix4.M03 && i != Matrix4.M13) {
                check(projection.val[i] == camera.combined.val[i], "shake changed projection scale");
            }
        }
        check(camera.combined.val[Matrix4.M03] == 0f && camera.combined.val[Matrix4.M13] == 0f,
                "shake mutated the camera");

        viewport.updateScreenShake(new ScreenShake() {
            @Override public void update(FitViewport activeViewport) {}
        });
        check(viewport.renderProjection(camera.combined) == camera.combined, "shake leaked into the next frame");
        backing[0] = WIDTH;
        backing[1] = HEIGHT;
        viewport.apply();
        check(Arrays.equals(glViewport, new int[]{0, 0, WIDTH, HEIGHT}), "updated display backing");
        System.out.println("Retina shake test passed");
    }
}
