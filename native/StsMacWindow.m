// Native Cocoa bridge for the Slay the Spire macOS port.
//
// Responsibilities:
//   * keep the standard macOS window buttons working (green = native fullscreen)
//   * restore the last window frame / fullscreen state across launches
//   * expose the real Cocoa drawable size to the HiDPI-aware LWJGL overlay
//   * keep the system cursor out of the game drawable
//   * pause the OpenAL device while the app is in the background
#import <Cocoa/Cocoa.h>
#import <jni.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <string.h>
#import <strings.h>

typedef struct ALCcontext_struct ALCcontext;
typedef struct ALCdevice_struct ALCdevice;
typedef char ALCboolean;
typedef ALCcontext *(*PFN_alcGetCurrentContext)(void);
typedef ALCdevice *(*PFN_alcGetContextsDevice)(ALCcontext *);
typedef ALCboolean (*PFN_alcIsExtensionPresent)(ALCdevice *, const char *);
typedef void (*PFN_alcDeviceControlSOFT)(ALCdevice *);
typedef void (*PFN_alGetListenerf)(int, float *);
typedef void (*PFN_alListenerf)(int, float);

static const int stsListenerGain = 0x100A; // AL_GAIN

static const NSInteger stsPrefsVersion = 2;

static void stsRunOnMain(dispatch_block_t block) {
    if ([NSThread isMainThread]) block(); else dispatch_sync(dispatch_get_main_queue(), block);
}

static NSUserDefaults *stsDefaults(void) {
    static NSUserDefaults *defaults;
    if (!defaults) defaults = [[NSUserDefaults alloc] initWithSuiteName:@"io.github.noahhhi.sts-modern"];
    return defaults;
}

static BOOL stsIsFullscreen(NSWindow *window) {
    return window != nil && ([window styleMask] & NSWindowStyleMaskFullScreen) != 0;
}

// The process also owns the ModTheSpire selector window and several hidden
// GLFW helper windows. Only the actual game window may drive saved geometry.
static BOOL stsIsGameWindow(NSWindow *window) {
    if (window == nil || ![window isVisible]) return NO;
    NSString *title = [window title];
    if (title.length == 0) return NO;
    return [title rangeOfString:@"slay the spire" options:NSCaseInsensitiveSearch].location != NSNotFound;
}

static NSWindow *stsFindWindow(void) {
    NSApplication *app = [NSApplication sharedApplication];
    NSWindow *fallback = nil;
    for (NSWindow *candidate in [app windows]) {
        if (!stsIsGameWindow(candidate)) continue;
        if (stsIsFullscreen(candidate)) return candidate;
        if (fallback == nil || [candidate frame].size.width > [fallback frame].size.width) {
            fallback = candidate;
        }
    }
    if (fallback != nil) return fallback;
    NSWindow *window = [app mainWindow];
    if (stsIsGameWindow(window)) return window;
    window = [app keyWindow];
    if (stsIsGameWindow(window)) return window;
    return nil;
}

static BOOL stsFrameIsUsable(NSRect rect) {
    if (rect.size.width < 800 || rect.size.height < 450) return NO;
    if (!isfinite(rect.origin.x) || !isfinite(rect.origin.y)) return NO;
    for (NSScreen *screen in [NSScreen screens]) {
        NSRect visible = [screen visibleFrame];
        NSRect overlap = NSIntersectionRect(rect, visible);
        if (overlap.size.width >= 400 && overlap.size.height >= 300) return YES;
    }
    return NO;
}

static void stsSaveFrame(NSWindow *window) {
    if (window == nil || !stsIsGameWindow(window) || stsIsFullscreen(window)) return;
    NSRect frame = [window frame];
    if (!stsFrameIsUsable(frame)) return;
    [stsDefaults() setObject:NSStringFromRect(frame) forKey:@"sts.windowFrame"];
}

static void stsDiagnostics(NSWindow *window, const char *stage) {
    if (window == nil) {
        fprintf(stderr, "[STSWIN] %s window=nil\n", stage);
        return;
    }
    NSRect frame = [window frame];
    NSRect content = [[window contentView] bounds];
    NSRect layout = [window contentLayoutRect];
    NSScreen *screen = [window screen];
    CGFloat safeTop = 0;
    if (@available(macOS 12.0, *)) {
        if (screen != nil) safeTop = [screen safeAreaInsets].top;
    }
    fprintf(stderr,
            "[STSWIN] %s title=%s frame=%.0fx%.0f content=%.0fx%.0f layout=%.0fx%.0f "
            "styleMask=0x%lx collectionBehavior=0x%lx fullscreen=%d screen=%.0fx%.0f safeTop=%.0f\n",
            stage, [[window title] UTF8String], frame.size.width, frame.size.height,
            content.size.width, content.size.height, layout.size.width, layout.size.height,
            (unsigned long)[window styleMask], (unsigned long)[window collectionBehavior],
            (int)stsIsFullscreen(window), screen ? [screen frame].size.width : 0,
            screen ? [screen frame].size.height : 0, safeTop);
}

#pragma mark - Game cursor

@interface StsGameCursor : NSObject
@property(nonatomic, weak, readonly) NSView *view;
- (instancetype)initWithView:(NSView *)view;
- (void)refresh;
- (void)restore;
- (void)detach;
@end

@implementation StsGameCursor {
    NSTrackingArea *_trackingArea;
    NSCursor *_transparentCursor;
}

- (instancetype)initWithView:(NSView *)view {
    self = [super init];
    if (!self) return nil;
    _view = view;

    NSBitmapImageRep *bitmap = [[NSBitmapImageRep alloc]
        initWithBitmapDataPlanes:NULL pixelsWide:16 pixelsHigh:16 bitsPerSample:8
        samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace
        bytesPerRow:0 bitsPerPixel:0];
    memset(bitmap.bitmapData, 0, bitmap.bytesPerRow * bitmap.pixelsHigh);
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(16, 16)];
    [image addRepresentation:bitmap];
    _transparentCursor = [[NSCursor alloc] initWithImage:image hotSpot:NSZeroPoint];

    NSTrackingAreaOptions options = NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect |
        NSTrackingCursorUpdate | NSTrackingMouseEnteredAndExited | NSTrackingMouseMoved |
        NSTrackingEnabledDuringMouseDrag;
    _trackingArea = [[NSTrackingArea alloc] initWithRect:NSZeroRect options:options owner:self userInfo:nil];
    [view addTrackingArea:_trackingArea];
    return self;
}

- (void)refresh {
    NSView *view = self.view;
    NSWindow *window = view.window;
    if (NSApp.isActive && window.isKeyWindow && window.isVisible) {
        NSPoint point = [view convertPoint:window.mouseLocationOutsideOfEventStream fromView:nil];
        if (NSMouseInRect(point, view.visibleRect, view.isFlipped)) {
            [_transparentCursor set];
            return;
        }
    }
    [self restore];
}

- (void)restore {
    if ([NSCursor currentCursor] == _transparentCursor) [[NSCursor arrowCursor] set];
}

- (void)detach {
    [self restore];
    [self.view removeTrackingArea:_trackingArea];
}

- (void)cursorUpdate:(NSEvent *)event { [self refresh]; }
- (void)mouseEntered:(NSEvent *)event { [self refresh]; }
- (void)mouseExited:(NSEvent *)event { [self restore]; }
- (void)mouseMoved:(NSEvent *)event {
    // WindowServer can show a different cursor from NSCursor.currentCursor
    // after a Space or focus change. Reassert the view's cursor on movement.
    [self refresh];
}

@end

static StsGameCursor *stsGameCursor;

static void stsAttachCursor(NSWindow *window) {
    if (!stsIsGameWindow(window) || window.contentView == nil) return;
    if (stsGameCursor.view != window.contentView) {
        [stsGameCursor detach];
        stsGameCursor = [[StsGameCursor alloc] initWithView:window.contentView];
    }
    [stsGameCursor refresh];
}

#pragma mark - Background audio pause

static void *stsFindOpenAL(void) {
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char *path = _dyld_get_image_name(i);
        if (path == NULL) continue;
        const char *slash = strrchr(path, '/');
        const char *name = slash ? slash + 1 : path;
        if (strcasecmp(name, "openal.dylib") && strcasecmp(name, "OpenAL")) continue;
        void *handle = dlopen(path, RTLD_LAZY | RTLD_NOLOAD | RTLD_FIRST);
        if (handle == NULL) continue;
        PFN_alcGetCurrentContext getContext = dlsym(handle, "alcGetCurrentContext");
        if (getContext != NULL && getContext() != NULL) return handle;
        dlclose(handle);
    }
    return NULL;
}

static void stsSetAudioPaused(BOOL pause) {
    static void *handle;
    static PFN_alcGetCurrentContext getContext;
    static PFN_alcGetContextsDevice getDevice;
    static PFN_alcIsExtensionPresent hasExtension;
    static PFN_alcDeviceControlSOFT pauseDevice, resumeDevice;
    static PFN_alGetListenerf getGain;
    static PFN_alListenerf setGain;
    static ALCcontext *pausedContext;
    static ALCdevice *pausedDevice;
    static float previousGain;

    if (!pause && pausedContext == NULL) return;
    if (handle == NULL) {
        handle = stsFindOpenAL();
        if (handle == NULL) return;
        getContext = dlsym(handle, "alcGetCurrentContext");
        getDevice = dlsym(handle, "alcGetContextsDevice");
        hasExtension = dlsym(handle, "alcIsExtensionPresent");
        pauseDevice = dlsym(handle, "alcDevicePauseSOFT");
        resumeDevice = dlsym(handle, "alcDeviceResumeSOFT");
        getGain = dlsym(handle, "alGetListenerf");
        setGain = dlsym(handle, "alListenerf");
    }

    ALCcontext *context = getContext();
    if (context == NULL) return;
    if (pausedContext != NULL && pausedContext != context) {
        pausedContext = NULL;
        pausedDevice = NULL;
    }
    if (pause == (pausedContext != NULL)) return;

    if (pause) {
        ALCdevice *device = getDevice ? getDevice(context) : NULL;
        if (device && pauseDevice && resumeDevice && hasExtension &&
            hasExtension(device, "ALC_SOFT_pause_device")) {
            pauseDevice(device);
            pausedDevice = device;
        } else if (getGain && setGain) {
            // Apple's original Intel OpenAL has no device-pause extension.
            getGain(stsListenerGain, &previousGain);
            setGain(stsListenerGain, 0.0f);
        } else {
            return;
        }
        pausedContext = context;
    } else {
        if (pausedDevice) {
            resumeDevice(pausedDevice);
            pausedDevice = NULL;
        } else {
            setGain(stsListenerGain, previousGain);
        }
        pausedContext = NULL;
    }
    fprintf(stderr, "[STSWIN] audio %s\n", pause ? "paused" : "resumed");
}

#pragma mark - Observers

static void stsInstallObservers(void) {
    static BOOL installed = NO;
    if (installed) return;
    installed = YES;
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserverForName:NSWindowDidEnterFullScreenNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        NSWindow *window = [note object];
                        if (!stsIsGameWindow(window)) return;
                        stsAttachCursor(window);
                        [stsDefaults() setBool:YES forKey:@"sts.wasFullscreen"];
                        stsDiagnostics(window, "entered-fullscreen");
                    }];
    [center addObserverForName:NSWindowDidExitFullScreenNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        NSWindow *window = [note object];
                        if (!stsIsGameWindow(window)) return;
                        stsAttachCursor(window);
                        [stsDefaults() setBool:NO forKey:@"sts.wasFullscreen"];
                        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                                       dispatch_get_main_queue(), ^{ stsSaveFrame(window); });
                        stsDiagnostics(window, "exited-fullscreen");
                    }];
    void (^geometryChanged)(NSNotification *) = ^(NSNotification *note) {
        NSWindow *window = note.object;
        stsSaveFrame(window);
        if (window == stsGameCursor.view.window) [stsGameCursor refresh];
    };
    [center addObserverForName:NSWindowDidMoveNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:geometryChanged];
    [center addObserverForName:NSWindowDidResizeNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:geometryChanged];
    [center addObserverForName:NSWindowDidBecomeKeyNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) { stsAttachCursor([note object]); }];
    [center addObserverForName:NSWindowDidResignKeyNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        if ([note object] == stsGameCursor.view.window) [stsGameCursor restore];
                    }];
    [center addObserverForName:NSWindowWillCloseNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        if ([note object] != stsGameCursor.view.window) return;
                        [stsGameCursor detach];
                        stsGameCursor = nil;
                    }];
    [center addObserverForName:NSApplicationDidResignActiveNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        [stsGameCursor restore];
                        stsSetAudioPaused(YES);
                        [stsDefaults() synchronize];
                    }];
    [center addObserverForName:NSApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        [stsGameCursor refresh];
                        stsSetAudioPaused(NO);
                    }];
    [center addObserverForName:NSApplicationWillTerminateNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        stsSaveFrame(stsFindWindow());
                        [stsDefaults() synchronize];
                    }];
}

#pragma mark - JNI entry points

JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM *vm, void *reserved) {
    (void)vm;
    (void)reserved;
    return JNI_VERSION_1_6;
}

JNIEXPORT void JNICALL Java_com_megacrit_cardcrawl_desktop_StsWindow_nativeApplyStartup
  (JNIEnv *env, jclass cls) {
    (void)env;
    (void)cls;
    stsRunOnMain(^{
        stsInstallObservers();
        NSUserDefaults *defaults = stsDefaults();
        // v1.2.10 and older could record a tiny helper window (160x160) as the
        // game frame. Reset those stale values exactly once.
        if ([defaults integerForKey:@"sts.prefsVersion"] < stsPrefsVersion) {
            [defaults removeObjectForKey:@"sts.windowFrame"];
            [defaults removeObjectForKey:@"sts.wasFullscreen"];
            [defaults setInteger:stsPrefsVersion forKey:@"sts.prefsVersion"];
        }
        NSWindow *window = stsFindWindow();
        if (window == nil) {
            fprintf(stderr, "[STSWIN] startup: game window not found yet\n");
            return;
        }
        [window setCollectionBehavior:([window collectionBehavior] | NSWindowCollectionBehaviorFullScreenPrimary)];
        NSRect frame = NSRectFromString([defaults stringForKey:@"sts.windowFrame"] ?: @"");
        if (stsFrameIsUsable(frame)) {
            [window setFrame:frame display:YES];
        }
        stsAttachCursor(window);
        stsSetAudioPaused(![NSApp isActive]);
        stsDiagnostics(window, "startup");
        BOOL wantFullscreen = [defaults boolForKey:@"sts.wasFullscreen"];
        if (wantFullscreen) {
            NSWindow *target = window;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                               if (!stsIsFullscreen(target)) {
                                   [[NSApplication sharedApplication] activateIgnoringOtherApps:YES];
                                   [target makeKeyAndOrderFront:nil];
                                   [target toggleFullScreen:nil];
                                   fprintf(stderr, "[STSWIN] restoring fullscreen\n");
                               }
                           });
        }
    });
}

JNIEXPORT jintArray JNICALL Java_com_megacrit_cardcrawl_desktop_StsWindow_nativeDrawableSize
  (JNIEnv *env, jclass cls) {
    (void)cls;
    static jint values[2];
    values[0] = 0;
    values[1] = 0;
    stsRunOnMain(^{
        NSWindow *window = stsFindWindow();
        if (window == nil) return;
        NSView *view = [window contentView];
        NSRect backing = [view convertRectToBacking:[view bounds]];
        values[0] = (jint)backing.size.width;
        values[1] = (jint)backing.size.height;
    });
    jintArray result = (*env)->NewIntArray(env, 2);
    (*env)->SetIntArrayRegion(env, result, 0, 2, values);
    return result;
}

JNIEXPORT void JNICALL Java_com_megacrit_cardcrawl_desktop_StsWindow_nativeToggleFullscreen
  (JNIEnv *env, jclass cls) {
    (void)env;
    (void)cls;
    stsRunOnMain(^{
        NSWindow *window = stsFindWindow();
        if (window == nil) return;
        [[NSApplication sharedApplication] activateIgnoringOtherApps:YES];
        [window makeKeyAndOrderFront:nil];
        [window toggleFullScreen:nil];
    });
}

JNIEXPORT jboolean JNICALL Java_com_megacrit_cardcrawl_desktop_StsWindow_nativeIsFullscreen
  (JNIEnv *env, jclass cls) {
    (void)env;
    (void)cls;
    static BOOL value;
    stsRunOnMain(^{ value = stsIsFullscreen(stsFindWindow()); });
    return value ? JNI_TRUE : JNI_FALSE;
}
