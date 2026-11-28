# v1.2.14 — macOS cursor follows game focus

## English

- The game uses its own pointer inside the active game view, including after
  switching focus or entering native fullscreen. The system cursor returns
  outside that view.
- Screen shake keeps the game pointer aligned with the mouse.
- **E** confirms a ready card selection, skips an optional card reward, or uses
  Continue after combat. In English, Simplified Chinese, and Traditional
  Chinese events it activates a sole, plain Leave or Continue option. On the
  map, point at an available destination and press **E** to enter it.
- The installer supports direct upgrades from v1.2.13.

## 中文

- 游戏绘图区内只显示游戏指针。切回游戏或进入原生全屏时，系统箭头继续隐藏，
  移出绘图区后恢复系统鼠标。
- 屏幕震动时，游戏指针保持和鼠标位置一致。
- **E** 可确认已选好的牌、跳过可跳过的选牌奖励，或在奖励界面继续。事件中，
  唯一选项为无附加条件的「离开」或「继续」时，按 **E** 即可触发。打开地图
  后，将鼠标指向可到达的房间，按 **E** 进入。
- 支持从 v1.2.13 直接升级。

# v1.2.13 — Stable Retina shake and Apple Silicon Steam discovery

## English

- The ARM64 Steamworks bridge now reports successful Steam initialization
  correctly. ModTheSpire can read the Steam Workshop subscription list again.
- Screen shake shifts the rendered scene while keeping the Retina viewport and
  projection scale fixed. This removes the brief stretching on impacts.
- The installer supports direct upgrades from v1.2.12.

## 中文

- 修正 ARM64 Steamworks 桥接对初始化结果的判断，恢复 ModTheSpire 自动读取
  Steam 创意工坊订阅列表。
- 战斗震动改为平移画面，Retina 视口和画面比例保持固定，受击时画面不会短暂拉伸。
- 支持从 v1.2.12 直接升级。

# v1.2.12 — Retina animations and audio recovery

## English

- Screen shake now sends logical dimensions to libGDX. The viewport scales once
  for Retina, keeping the full scene visible while attacks animate.
- OpenAL Soft now resumes playback when the game returns to the foreground. On
  Intel OpenAL without device pause support, the patch mutes in the background
  and restores the previous listener volume on return.
- The installer can upgrade directly from v1.2.11.

## 中文

- 攻击等动画触发屏幕震动时，视口按逻辑尺寸更新。Retina 缩放只应用一次，画面
  保持完整，保留正常的震动效果。
- 切回游戏时恢复 OpenAL Soft 播放。Intel 原版 OpenAL 缺少设备暂停功能时，
  退到后台将游戏静音，回到前台恢复原音量。
- 支持从 v1.2.11 直接升级。

# v1.2.11 — Native fullscreen restored, window state remembered

## English

- The green button is a real macOS full-screen button again (two arrows, not
  zoom). The game window keeps `NSWindowCollectionBehaviorFullScreenPrimary`,
  so close / minimize / fullscreen work through the standard title-bar
  controls, including in fullscreen where they reveal with the menu bar.
- Native fullscreen is now restored on the next launch when that is how the
  game was last closed; a windowed exit restores its exact frame. Only the
  actual game window participates, so the ModTheSpire selector and hidden
  GLFW helper windows can no longer overwrite the saved geometry (a 160×160
  helper frame from the previous build is discarded once).
- The installer adds `NSPrefersDisplaySafeAreaCompatibilityMode=false` to the
  Steam app bundle and re-registers it with LaunchServices. Without this,
  macOS treats the JVM as a camera-housing compatibility app and letterboxes
  the full-screen Space on all sides. With it, the game fills the whole area
  below the notch strip; the 32 pt strip that macOS reserves for the camera
  housing is the only remaining inset, exactly as with other native macOS
  full-screen apps. `uninstall.sh` restores the original plist.
- OpenAL is paused while the app is in the background and resumed on
  activation, so menu music and sounds stop when the game is not frontmost
  (rendering was already paused via `backgroundFPS = -1`).

## 中文

- 绿色按钮恢复为真正的 macOS 全屏键（双向箭头，不再是缩放“+”）。窗口保留
  `NSWindowCollectionBehaviorFullScreenPrimary`，关闭 / 最小化 / 全屏都可以
  通过标题栏三色按钮操作；全屏时与普通 macOS 应用一样随菜单栏上滑显示。
- 退出时如果是原生全屏，下次启动会恢复全屏；如果是窗口退出，则恢复精确的
  窗口位置和大小。只有真正的游戏窗口会参与保存，ModTheSpire 选择器和 GLFW
  隐藏辅助窗口不会再覆盖窗口尺寸（旧版本留下的 160×160 记录会一次性清除）。
- 安装器会向 Steam 应用写入 `NSPrefersDisplaySafeAreaCompatibilityMode=false`
  并重新注册 LaunchServices。否则 macOS 会把 JVM 当作“相机遮挡兼容模式”
  应用，在全屏 Space 四周加 letterbox。写入后游戏会铺满刘海条带以下的全部
  区域；顶部只剩 macOS 为摄像头预留的 32 pt 条带，和普通原生全屏应用一致。
  `uninstall.sh` 会恢复原始 Info.plist。
- 应用退到后台时暂停 OpenAL 设备，回到前台恢复，因此菜单音乐和音效不会在
  后台继续播放（渲染此前已由 `backgroundFPS = -1` 暂停）。

# v1.2.10 — Fill everything below the notch strip

## English

- The remaining top strip came from macOS itself: the JVM process is treated as
  a camera-housing compatibility app, so its fullscreen Space is letterboxed to
  the visible area (`923pt` on this 14" Air) and the notch strip stays black.
  The `NSPrefersDisplaySafeAreaCompatibilityMode` opt-out is not honored for
  this JVM, so the window cannot draw into that strip.
- Fullscreen is therefore **windowed fullscreen** again: the green button zooms
  the normal titled window to the visible frame below the notch, and the game
  fills that area completely (drawable-sized viewport, no internal letterbox).
  The menu bar/notch strip stays as the system draws it — nothing below it is
  black.
- Red/yellow/green remain normal macOS buttons (close/minimize/zoom). The window
  frame is persisted in `NSUserDefaults` and restored on every launch; the
  game's own Fullscreen/Borderless settings remain inert.
- `getBackBufferWidth/Height` now use the real Cocoa drawable size, so the
  viewport and font scale follow the actual backing store instead of LWJGL's
  cached window size.

## 中文

- 顶部残留黑条来自 macOS 本身：JVM 进程被当作“相机遮挡兼容模式”应用，全屏
  Space 被 letterbox 到可见区（这台 14 寸 Air 是 `923pt`），刘海条带保持黑色。
  `NSPrefersDisplaySafeAreaCompatibilityMode` 对这个 JVM 不生效，窗口无法画进
  那条区域。
- 因此全屏改回 **窗口化全屏**：绿色按钮把普通带标题栏窗口缩放到刘海下方的
  可见区域，游戏完整铺满该区域（viewport 按真实 drawable 计算，没有内部
  letterbox）。菜单栏/刘海条带保持系统原样，其下方不再有黑边。
- 红/黄/绿仍是标准 macOS 按钮（关闭/最小化/缩放）。窗口 frame 存入
  `NSUserDefaults`，每次启动恢复；游戏设置里的 Fullscreen/Borderless 仍然无效。
- `getBackBufferWidth/Height` 改用真实 Cocoa drawable 尺寸，viewport 与字体
  缩放跟随实际 backing，而不是 LWJGL 缓存的窗口尺寸。

---

# v1.2.9 — Native macOS window control only

## English

- The game's own Fullscreen / Borderless Fullscreen toggles are now inert and the
  saved display flags are ignored. Window mode is controlled exclusively by the
  standard macOS traffic-light buttons, exactly like any other Mac app.
- Green button: native macOS fullscreen (a normal fullscreen Space). The window
  fills the screen below the notch, and moving the pointer to the top reveals
  the menu bar and title bar again. Yellow minimizes, red closes.
- Window style is remembered across launches via
  `NSUserDefaults` (`io.github.noahhhi.sts-modern`): the windowed frame is saved
  on move/resize/exit-fullscreen, and if the game was quit in fullscreen the
  next launch re-enters fullscreen after the window appears.
- `StsViewport` still stretches the design canvas over the drawable, so neither
  mode shows letterbox bars and the cached UI layout is unchanged.
- Keep the v1.2.6 BaseMod HiDPI fix, idle background rendering and stable
  display config.

## 中文

- 游戏设置里的 Fullscreen / Borderless 开关现在不再生效，保存的显示标志也被忽略；
  窗口模式完全由 macOS 标准的三色按钮控制，和普通 Mac 应用一致。
- 绿色按钮：进入原生 macOS 全屏（普通全屏 Space），窗口铺满刘海以下区域，
  鼠标移到顶部会重新显示菜单栏和标题栏；黄色最小化、红色关闭照常工作。
- 通过 `NSUserDefaults`（`io.github.noahhhi.sts-modern`）记忆窗口样式：移动/缩放/
  退出全屏时保存窗口 frame；如果上次是在全屏状态退出，下次启动会在窗口出现后
  自动进入全屏。
- `StsViewport` 继续把设计画布拉伸铺满 drawable，两种模式都没有 letterbox 黑边，
  UI 缓存布局不受影响。
- 保留 v1.2.6 的 BaseMod HiDPI 修复、后台暂停和显示配置稳定性。

---

# v1.2.8 — Live windowed fullscreen with working window buttons

## English

- Fullscreen and borderless-fullscreen are now **windowed fullscreen**: the game
  keeps a normal titled macOS window (red/yellow/green buttons, minimize and
  zoom all work) and simply maximizes it to the visible screen area. No
  exclusive fullscreen Space, no borderless style, no hidden title bar.
- Switching between windowed and fullscreen is live again — no restart. Entering
  fullscreen saves the current window frame and maximizes; leaving restores it
  (a screen-sized frame is shrunk to a normal `1280x800` window so windowed mode
  is actually usable).
- The game draws through `StsViewport`, which stretches the fixed design canvas
  over the whole content area. The earlier top/bottom letterbox band is gone and
  the cached UI layout is untouched, so nothing shifts.
- The launcher no longer sets `Window.undecorated=true` or
  `Window.startNativeFullscreen=true`; the native helper only changes the frame
  and uses `visibleFrame`, so the menu bar/notch strip stays as-is.
- Restores the normal Settings behaviour for Fullscreen / Borderless /
  resolution options (they apply immediately instead of showing Restart
  Required). The v1.2.6 BaseMod HiDPI fix, idle-background rendering and stable
  `info.displayconfig` stay in place.

## 中文

- 全屏 / 无边框全屏改为 **窗口化全屏**：游戏始终是正常的带标题栏 macOS 窗口
  （红黄绿三个按键、最小化、缩放都可用），只是把窗口最大化到可见屏幕区域。
  不使用独占全屏 Space，不切换无边框样式，不隐藏标题栏。
- 窗口 ↔ 全屏恢复为**实时切换**，无需重启：进入全屏时保存当前窗口 frame 并
  最大化，退出时恢复（如果保存的是整屏尺寸，会收缩成 `1280x800` 的正常窗口，
  保证窗口模式可用）。
- 渲染改用 `StsViewport`：固定设计画布拉伸铺满整个内容区，顶部/底部 letterbox
  黑边消失；UI 缓存布局不变，不会错位。
- 启动器不再设置 `Window.undecorated=true` 或
  `Window.startNativeFullscreen=true`；原生辅助库只改 frame 并使用
  `visibleFrame`，菜单栏/刘海条带保持原样。
- 恢复设置里 Fullscreen / Borderless / 分辨率选项的正常行为（即时生效，不再
  提示 Restart Required）。v1.2.6 的 BaseMod HiDPI 修复、后台暂停和
  `info.displayconfig` 稳定性保持不变。

---

# v1.2.7 — No top letterbox band when switching to fullscreen

## English

- Fixes the extra black band at the top after switching windowed → fullscreen.
  The logical canvas (`Settings.WIDTH/HEIGHT`) is computed once at startup from
  the real window size (windowed: `1470x895`). The old build applied fullscreen
  live, growing the window to the `1470x923` visible area while the canvas
  stayed `1470x895`; the `FitViewport` preserved that aspect and centered the
  frame, which shows as a top/bottom band (the top one is what you saw).
- Fullscreen / borderless-fullscreen / resolution changes now save the setting
  and show the vanilla **Restart Required** text instead of resizing the window
  mid-session. The next launch builds the canvas from the real fullscreen size,
  so it fills edge to edge without a band.
- This keeps the saved mode stable (`Settings.SAVED_*`, no shrinking
  `info.displayconfig`) and avoids the UI misalignment that a live canvas resize
  causes, because cached UI positions are computed from `Settings.WIDTH/HEIGHT`
  at startup.
- Windowed resizing still follows the canvas aspect; live fullscreen layout
  changes remain restart-scoped, matching the game's own design.

## 中文

- 修复“窗口切到全屏后顶部多出一条黑边”。逻辑画布 `Settings.WIDTH/HEIGHT` 在启动
  时按真实窗口尺寸计算（窗口模式 `1470x895`）。旧版本会实时应用全屏，把窗口
  拉高到可见区 `1470x923`，但画布仍是 `1470x895`，`FitViewport` 保持该比例并
  居中，于是上下各留一条 letterbox，顶部那条就是看到的黑边。
- 现在全屏 / 无边框全屏 / 分辨率切换只保存设置，并显示原版的
  **Restart Required** 提示，不再在运行中改变窗口；下次启动用真实全屏尺寸
  重新构建画布，直接铺满，没有黑边。
- 同时保持 `info.displayconfig` 不再递减（写 `Settings.SAVED_*`），也避免了
  实时改画布导致的 UI 错位（UI 位置是在启动时按 `Settings.WIDTH/HEIGHT` 算好并
  缓存的）。
- 窗口模式的缩放仍按画布比例跟随；全屏布局变更按原版设计走重启生效。

---

# v1.2.6 — Crisp BaseMod text, idle background, stable display state

## English

- Fixes the blurred text that appeared only after loading BaseMod. BaseMod's
  `ApplyScreenPostProcessor` always rendered the frame into a logical-size
  `1470x895` FBO and then upscaled it to the `2940x1790` Retina backbuffer, even
  when no post-processor was registered. The installer now patches that
  Workshop class so the FBO path is skipped while `postProcessors` is empty.
  Verified by screenshot: menu edge energy went from `82` back to `145`
  (vanilla `147`), logo from `185` to `380` (vanilla `387`).
- The patch is applied to the user's own `BaseMod.jar`, with the original kept
  next to the installer backup and restored by `uninstall.sh`. Unknown BaseMod
  builds are left untouched with a warning; the hash of the supported build is
  pinned in `supported-basemod.sha256`.
- Window focus loss now stops rendering: `backgroundFPS` is set to `-1`, so an
  unfocused/paused game does not keep drawing frames. The loop still ticks at a
  low rate only to process events.
- Fullscreen/borderless toggles no longer write the live window height into
  `info.displayconfig`. They write `Settings.SAVED_WIDTH/SAVED_HEIGHT`, so the
  saved resolution no longer shrinks by the title-bar height on every toggle
  and switching back to windowed mode survives restarts.

## 中文

- 修复只有加载 BaseMod 后文字才发糊的问题。BaseMod 的
  `ApplyScreenPostProcessor` 在没有任何 post-processor 时也会把整帧画到逻辑尺寸
  `1470x895` 的 FBO，再放大到 `2940x1790` 的 Retina drawable。安装器现在会
  修改 Workshop 里的这个类：`postProcessors` 为空时跳过 FBO 路径。截图实测：
  菜单边缘强度 `82 → 145`（原版 `147`），Logo `185 → 380`（原版 `387`）。
- 只修改用户本机的 `BaseMod.jar`，原文件保留在安装器备份目录，
  `uninstall.sh` 会原样恢复；未知版本只给出警告不改动。支持版本哈希固定在
  `supported-basemod.sha256`。
- 窗口失焦后停止绘制：`backgroundFPS` 设为 `-1`，后台/暂停时不再持续出帧，
  仅保留低频事件循环。
- 全屏/无边框切换不再把当前窗口高度写进 `info.displayconfig`，改用
  `Settings.SAVED_WIDTH/SAVED_HEIGHT`，避免每次切换高度递减（标题栏高度），
  并修复“全屏退出后重启无法切回窗口模式”的状态问题。

---

# v1.2.5 — HiDPI fill on notch MacBooks

## English

- Fixes the thick left/right black bars reported on the new notch MacBook. The
  overlay kept the logical canvas at the saved window size (`1470x956`) while
  macOS clamps the real window to `1470x895` (or `1470x923` in fullscreen), so
  the `FitViewport` preserved the wrong aspect ratio. `LwjglGraphics` now copies
  the real window size into the logical canvas right after the window is
  created; the viewport fills the whole drawable area.
- Fullscreen and borderless-fullscreen now request an **undecorated** window, so
  the 28 pt title bar is no longer wasted and the game fills everything below
  the menu-bar/notch strip.
- Verified on a MacBook Air M2 (`2560x1664`, notch): window `1470x923`, backing
  `2940x1846`, GL viewport `0,0 2940x1846`, pixel scale `2.0`. No side bars and
  no title bar; HiDPI is active at 2x.
- The 33 pt menu-bar strip (which contains the notch) remains visible: hiding
  it needs `NSApplicationPresentationHideMenuBar` through a native helper,
  which is outside this build. Everything the game can draw below that strip is
  filled edge to edge.
- Adds `tests/test-display-overlay.sh` and `display-overlay.sha256`; the release
  build fails if the two patched display classes drift.

## 中文

- 修复新刘海屏 MacBook 上全屏时左右两条粗黑边。原因是 overlay 把逻辑画布固定
  在保存的窗口尺寸 `1470x956`，而 macOS 实际窗口是 `1470x895`（全屏时
  `1470x923`），`FitViewport` 按错误比例做 letterbox。现在 `LwjglGraphics`
  在窗口创建后把真实窗口尺寸写回逻辑画布，viewport 会铺满整个 drawable。
- 全屏 / 无边框全屏改为请求 **无标题栏** 窗口，不再浪费 28 pt 的标题栏，游戏
  会一直铺到菜单栏/刘海条下方。
- 在 MacBook Air M2（`2560x1664`，刘海屏）实测：窗口 `1470x923`，backing
  `2940x1846`，GL viewport `0,0 2940x1846`，像素比例 `2.0`。没有左右黑边，
  也没有标题栏，HiDPI 为 2 倍渲染。
- 顶部 33 pt 菜单栏（刘海所在条带）仍然显示：要让它隐藏需要原生
  `NSApplicationPresentationHideMenuBar` 辅助库，不在本次构建范围内；除此之外的区域已铺满。
- 新增 `tests/test-display-overlay.sh` 与 `display-overlay.sha256`，两个
  显示类被改动时发布会直接失败。

---

# v1.2.4 — BaseMod patch compatibility for the modded launch

## English

- Fixes the arm64 modded launch failing while BaseMod patches
  `CardCrawlGame.loadPostCombat`:
  `javassist.CannotCompileException: [source error] no such field: i`.
- Root cause was the game overlay, not the curl download. The upstream HiDPI
  port recompiled `CardCrawlGame` from decompiled source. That class kept the
  game logic but lost its `LocalVariableTable` and shifted every source line
  number. ModTheSpire inserts patches by line and binds named locals; BaseMod's
  `CustomRewardLoad` reads the local `i`, so javassist fell back to field
  lookup and aborted. PKG and curl installs shared the same broken class.
- Rebuilds `CardCrawlGame.class` from the unmodified Steam bytecode and inserts
  only the required `StsDisplay.onWindowResize` call in `resize(int, int)`.
  Line numbers, locals, and every other method stay byte-identical to the
  Steam 12-18-2022 jar.
- Stops shipping recompiled copies of helper classes that are identical to the
  original (`CardCrawlGame$1`, `CardCrawlGame$2`, `CardCrawlGame$GameMode`,
  `Settings$1`, `Settings$GameLanguage`, `ToggleButton$1`,
  `ToggleButton$ToggleBtnType`). The untouched originals keep their debug
  metadata.
- Adds `tests/test-overlay-debug-info.py` to the release build. It parses the
  shipped class and fails if `loadPostCombat` loses its `LocalVariableTable`
  or the local `i`, or if the resize hook disappears.
- Verified offline with ModTheSpire 3.30.3 and BaseMod 5.56.0: the old class
  reproduces `no such field: i` at the locator's line; the rebuilt class binds
  `i` and the two other `CardCrawlGame` insert patches (`sb`, `camera`) cleanly.
- Verified v1.2.1-v1.2.3 installations upgrade in place. Unknown builds are
  still refused without touching the game.

## 中文

- 修复 Apple Silicon 模组启动在 BaseMod 打补丁阶段中止的问题：
  `javassist.CannotCompileException: [source error] no such field: i`。
- 根因不是 curl 下载，而是游戏 class overlay：上游 HiDPI 版本用反编译源码
  重新编译了 `CardCrawlGame`，逻辑虽然保留，但 `LocalVariableTable` 丢失、
  源码行号整体改变。ModTheSpire 按行号插入补丁并按名字绑定局部变量，
  BaseMod 的 `CustomRewardLoad` 需要局部变量 `i`，javassist 只能当作字段
  查找，于是报错。PKG 和 curl 安装共用同一份有问题的 class。
- 改为直接从 Steam 原版字节码构造 `CardCrawlGame.class`，仅在
  `resize(int, int)` 中插入必要的 `StsDisplay.onWindowResize` 调用；行号、
  局部变量表以及其余方法都与 12-18-2022 Steam jar 完全一致。
- 不再覆盖与原版完全相同、但被重新编译过的辅助类（`CardCrawlGame$1`、
  `$2`、`$GameMode`、`Settings$1`、`Settings$GameLanguage`、
  `ToggleButton$1`、`ToggleButton$ToggleBtnType`），保留原版调试信息。
- 构建新增 `tests/test-overlay-debug-info.py`：解析发布 class，检查
  `loadPostCombat` 是否仍有 `LocalVariableTable` 和局部变量 `i`，以及 resize
  钩子是否存在，缺失即失败。
- 使用 ModTheSpire 3.30.3 + BaseMod 5.56.0 离线验证：旧 class 在定位行复现
  `no such field: i`；新 class 可绑定 `i`，另外两个 `CardCrawlGame` 插入补丁
  （`sb`、`camera`）同样通过。
- 已验证 v1.2.1 至 v1.2.3 可原地升级；未知 build 仍会在零写入状态下拒绝。

---

# v1.2.3 — Local Workshop modded launch

## English

- Replaces only `MtsFinder.class` in the installed `mts-launcher.jar` with a
  Java 8 shim. The existing `Main.class` still links; no SteamAPI/SteamUGC calls
  occur in the finder, and the launcher's old native libraries remain untouched.
- Finds downloaded ModTheSpire in the game/default Steam library and modern or
  legacy `libraryfolders.vdf` paths. Writes `steam_appid.txt=646570` and logs the
  local Workshop path with actionable missing-download diagnostics.
- Both PKG and curl use the same installer. Preserves the original MTS JAR,
  records original/installed hashes, detects tampering, and restores it during
  rollback or uninstall. Supports verified v1.2.1/v1.2.2 upgrades.
- Ships only the replacement class and source, not the original launcher JAR.
  The curl installer pins v1.2.3 and the release ZIP SHA-256.
- Acceptance: bundled Java 8 resolved the actual downloaded Workshop path, then
  handed a controlled child JAR to `Main.class` and exited 0 in under 10 seconds.
  The launcher path contained no SteamAPI/UnsatisfiedLinkError. The real
  ModTheSpire/game child was not allowed to play audio during this test, so this
  is launcher acceptance rather than a gameplay claim. ModTheSpire's own
  child-process Steam discovery remains outside this shim.

## 中文

- 仅替换 `mts-launcher.jar` 内的 `MtsFinder.class`，保持 Java 8 和原方法签名；
  不调用 SteamAPI/SteamUGC，不替换旧 native，也不改动 `Main.class`。
- 从本地 Steam Workshop 内容和 `libraryfolders.vdf` 新旧路径查找已下载的
  ModTheSpire，写入 `steam_appid.txt=646570` 并记录实际路径及缺失提示。
- PKG/curl 共用安装路径；原版 MTS JAR 备份、安装状态校验、失败回滚和卸载恢复
  均覆盖本次修改。支持已验证的 v1.2.1/v1.2.2 原地升级。
- 真实 bundled Java 测试先解析出本机已下载的 Workshop 路径，再向 `Main.class`
  交接一个受控子 JAR，10 秒内退出码为 0，日志无
  SteamAPI/UnsatisfiedLinkError。测试期间未让真实游戏子进程播放音频，因此这
  是 launcher 验收，不声称已完成游戏内测试。ModTheSpire 子进程自身的 Steam
  查询仍不在本次 shim 修改范围。

---

# v1.2.2 — 无 Rosetta 原生启动修复

## 中文

- 将 Steam 游戏入口从 Bash 脚本改为最低支持 macOS 11 的 Universal
  (`arm64` + `x86_64`) Mach-O 启动器。新版原生 Apple Silicon Steam 客户端现在
  可以直接创建游戏进程；Apple Silicon 不再要求安装 Rosetta。启动器仍会继承
  Steam 上下文、转发启动参数，并选择安装器放入的本机架构 Zulu JRE。安装时会
  只保留主机 launcher slice，避免该游戏的 Steam 旧元数据强制选择 Intel。
- 重新构建 ARM64 OpenAL Soft 并强制 `minos 11.0`；发布门禁现在会检查启动器与
  所有补丁 native 的最低系统版本，防止在新系统构建时意外抬高兼容下限。
- 同一 Universal PKG/ZIP 支持 Intel (`x86_64`) 与 Apple Silicon (`arm64`)，
  两种架构均使用 Azul Zulu OpenJDK 8.96.0.205 原生 JRE。
- 窗口、无边框、设置内全屏与绿色按钮统一为支持 Retina 的 macOS 原生 Space
  全屏路径。
- 1440×900 游戏逻辑画布使用完整 2× HiDPI backing，窗口与全屏均以
  2880×1800 OpenGL backing/viewport 渲染；输入仍保持 1440×900 point 坐标。
- 普通窗口最大尺寸跟随当前逻辑桌面（当前配置为 1440×900），不再按面板
  2560×1600 物理像素反推 1280×800 上限。窗口比例仍可在 4:3–21:9 内连续调整；
  安全 viewport 与输入映射会对其他比例居中适配，不再拉伸或错位 UI。
- 同一 build 重复运行 PKG 会严格复核 payload fingerprint、原版备份、当前 JAR、
  JRE 全文件、启动器和 Info.plist；完全一致时返回成功，损坏、半安装或同版本
  不同 build 仍安全拒绝。游戏正常改写 `info.displayconfig` 后也可安全重复安装。
- 已验证的正式 v1.2.1 可直接升级到 v1.2.2。升级从原版备份重建候选，不叠加旧
  补丁；失败自动恢复 v1.2.1，成功后仍保留同一份原版备份供卸载还原。
- Retina drawable 跟随 macOS backing scale，最高使用完整 2×；在“看起来像
  1440×900”模式下允许 2880×1800 backing，再由 WindowServer 缩放到物理面板。
- 窗口现在可自由缩放；UI/输入继续使用逻辑点，OpenGL 与字体使用 Retina backing
  像素。4:3 到 21:9 之间可连续自由调整，仅拦截会破坏布局的极窄/极宽比例
  （最小 800×450）；同时修复重复创建菜单 BGM/环境音，以及退出动画误写窗口
  尺寸的问题。resize 不再重建任何游戏 UI/音频对象，而是保持固定逻辑画布并
  映射输入与物理 viewport。
- 新安装链会自动查找 Steam 库、严格校验原版 jar SHA-256、校验自身 payload、
  备份原文件，并在失败时自动回滚；不再提供危险的 `--force` 绕过。
- Release 不含游戏本体。新增 JNI 的 LWJGL 从源码构建为 Universal；安装器根据
  主机只写入 arm64 或 x86_64 slice。Intel 所需的其他 native 来自用户已校验的
  原版 jar；arm64 bridge 以独立文件名加载 ABI 匹配的 API。安装后的 JRE、启动器
  与所有 macOS native 均只包含当前处理器架构；Intel 路径会移除三个 i386-only
  旧 libGDX 条目，只保留 x86_64 对应库。

安装优先下载 `SlayTheSpire-Modern-macOS-v1.2.2-universal.pkg`；若 PKG 无法使用，
下载 ZIP 并双击 `Install SlayTheSpire Modern macOS.command`。卸载运行
`uninstall.sh`。

## English

- Replaces the Bash Steam entry point with a Universal (`arm64` + `x86_64`)
  Mach-O launcher targeting macOS 11. The native Apple Silicon Steam client can
  now spawn the game without Rosetta. The launcher preserves Steam's process
  context, forwards launch arguments, and executes the architecture-matched
  bundled Zulu JRE. Installation keeps only the host launcher slice so this
  game's legacy Steam metadata cannot force the Intel path on Apple Silicon.
- Rebuilds arm64 OpenAL Soft with a macOS 11.0 deployment target. Release gates
  now reject launchers or patch-native libraries whose minimum OS drifts above
  the documented macOS 11 baseline.
- One Universal PKG/ZIP supports Intel (`x86_64`) and Apple Silicon (`arm64`),
  with native Azul Zulu OpenJDK 8.96.0.205 JREs for both architectures.
- Windowed, borderless, in-game fullscreen, and the green window button share
  the Retina-aware native macOS Space fullscreen path.
- A 1440×900 game canvas now uses a complete 2× HiDPI surface, rendering
  windowed and fullscreen OpenGL backing/viewports at 2880×1800 while input
  remains in 1440×900 point coordinates.
- Normal-window maximum size follows the current logical desktop (1440×900 in
  this configuration), rather than deriving a 1280×800 cap from the panel's
  2560×1600 physical pixels. Windows remain continuously adjustable from 4:3
  through 21:9, with a centered safe viewport and matching input transform.
- Repeating the exact PKG build now validates the payload fingerprint, original
  backup, current JAR, every JRE file, launcher, and `Info.plist`, then returns
  success. Corrupt, partial, or same-version/different-build states are still
  rejected safely, while normal post-launch `info.displayconfig` changes remain
  accepted.
- A verified official v1.2.1 install upgrades in place. The candidate is rebuilt
  from the preserved original rather than layered over the old patch; failure
  restores v1.2.1, while success retains the same original backup for uninstall.
- Retina drawables follow the macOS backing scale up to a complete 2×. In
  “Looks like 1440×900” mode, the game may use a 2880×1800 backing surface and
  lets WindowServer perform the final resampling to the physical panel.
- Windows are freely resizable: UI/input remain in logical points while OpenGL
  and fonts use Retina backing pixels. Ratios remain continuously adjustable
  from 4:3 through 21:9; only layout-breaking extremes are clamped (minimum
  800×450). Resizing no longer duplicates menu music/ambience or persists
  teardown-animation dimensions: it keeps a stable logical canvas and maps
  input/backing viewports without reconstructing game UI or audio objects.
- The installer discovers Steam libraries, strictly validates the original jar
  and its own payload, preserves exact originals, and automatically rolls back
  failures. The unsafe checksum-bypass option has been removed.
- No game content is shipped. LWJGL with the new JNI is built Universal from
  source, then the installer writes only the host slice. Other Intel natives
  come from the user's validated original jar; the arm64 bridge loads its
  ABI-matched API under a separate name. The installed JRE, launcher, and every
  macOS native contain only the detected processor architecture. The Intel
  path removes three obsolete i386-only libGDX entries and keeps the x86_64
  counterparts.

Prefer the Universal PKG. Use the ZIP and double-click command as a fallback;
run `uninstall.sh` to restore the originals.
