#import <Cocoa/Cocoa.h>
#import <ServiceManagement/ServiceManagement.h>
#import <dlfcn.h>
#import "Sync.h"

#define T(key) NSLocalizedString(key, nil)
typedef int (*GetBrightness)(CGDirectDisplayID, float *);

@interface App : NSObject <NSApplicationDelegate, NSMenuDelegate>
@property (strong) NSStatusItem *icon;
@property (strong) NSMenuItem *status, *syncItem, *loginItem;
@property (strong) NSTimer *timer;
@property (strong) Sync *sync;
@property GetBrightness getBrightness;
@property CGDirectDisplayID display;
@end

@implementation App
- (BOOL)connect {
    void *ds = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY);
    void *cb = dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_LAZY);
    if (!ds || !cb) return NO;
    _getBrightness = (GetBrightness)dlsym(ds, "DisplayServicesGetBrightness");
    id keyboard = [NSClassFromString(@"KeyboardBrightnessClient") new];
    if (!keyboard || !_getBrightness) return NO;
    for (NSString *method in @[@"copyKeyboardBacklightIDs", @"isKeyboardBuiltIn:",
                               @"brightnessForKeyboard:", @"setBrightness:forKeyboard:",
                               @"isAutoBrightnessEnabledForKeyboard:", @"enableAutoBrightness:forKeyboard:"]) {
        if (![keyboard respondsToSelector:NSSelectorFromString(method)]) return NO;
    }
    for (NSNumber *number in [keyboard copyKeyboardBacklightIDs]) {
        uint64_t key = number.unsignedLongLongValue;
        if ([keyboard isKeyboardBuiltIn:key] && validLevel([keyboard brightnessForKeyboard:key])) {
            _sync = [[Sync alloc] initWithKeyboard:keyboard identifier:key];
            return YES;
        }
    }
    return NO;
}

- (float)screenLevel {
    if (!_display || !CGDisplayIsOnline(_display) || !CGDisplayIsBuiltin(_display)) {
        _display = 0;
        CGDirectDisplayID ids[32];
        uint32_t count = 0;
        if (CGGetOnlineDisplayList(32, ids, &count) != kCGErrorSuccess) return -1;
        for (uint32_t i = 0; i < count; i++) {
            if (CGDisplayIsBuiltin(ids[i])) { _display = ids[i]; break; }
        }
    }
    float level = -1;
    if (!_display || _getBrightness(_display, &level) != 0) { _display = 0; return -1; }
    return level;
}

- (void)refresh:(id)sender {
    NSString *text;
    if (!_timer) {
        text = T(@"Sync paused");
    } else {
        float level = [self screenLevel];
        if (!validLevel(level)) {
            text = [_sync restore] ? T(@"Waiting for built-in display") : T(@"Couldn’t restore keyboard brightness");
        } else if (![_sync update:level]) {
            text = T(@"Couldn’t adjust keyboard brightness");
        } else {
            text = level == 0 ? T(@"Keyboard backlight off") : T(@"Keyboard turns off at 0% screen brightness");
        }
    }
    if (![_status.title isEqualToString:text]) {
        _status.title = text;
        _icon.button.toolTip = text;
    }
}

- (void)setSyncEnabled:(BOOL)enabled {
    if (enabled) {
        _timer = [NSTimer timerWithTimeInterval:0.65 target:self selector:@selector(refresh:)
                                      userInfo:nil repeats:YES];
        _timer.tolerance = 0.12;
        [[NSRunLoop mainRunLoop] addTimer:_timer forMode:NSRunLoopCommonModes];
    } else {
        if (![_sync restore]) {
            _status.title = T(@"Couldn’t restore keyboard brightness");
            return;
        }
        [_timer invalidate];
        _timer = nil;
    }
    _syncItem.state = enabled ? NSControlStateValueOn : NSControlStateValueOff;
    [NSUserDefaults.standardUserDefaults setBool:!enabled forKey:@"Paused"];
    [self refresh:nil];
}

- (void)toggleSync:(id)sender {
    [self setSyncEnabled:!_timer];
}

- (void)menuWillOpen:(NSMenu *)menu {
    SMAppServiceStatus status = SMAppService.mainAppService.status;
    _loginItem.state = status == SMAppServiceStatusEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    _loginItem.title = status == SMAppServiceStatusRequiresApproval ?
        T(@"Approve in Login Items…") : T(@"Launch at Login");
}

- (void)toggleLogin:(id)sender {
    SMAppService *service = SMAppService.mainAppService;
    NSError *error = nil;
    if (service.status == SMAppServiceStatusEnabled) {
        [service unregisterAndReturnError:&error];
    } else if (service.status != SMAppServiceStatusRequiresApproval) {
        [service registerAndReturnError:&error];
    }
    if (service.status == SMAppServiceStatusRequiresApproval) {
        [SMAppService openSystemSettingsLoginItems];
    } else if (error) {
        [[NSAlert alertWithError:error] runModal];
    }
}

- (void)applicationDidFinishLaunching:(NSNotification *)note {
    BOOL available = [self connect];
    if ([NSProcessInfo.processInfo.arguments containsObject:@"--check"]) {
        BOOL ok = available && validLevel([self screenLevel]);
        puts(ok ? "Built-in display and keyboard detected." : "Brightness unavailable.");
        exit(ok ? 0 : 1);
    }
    if (!available) {
        NSAlert *alert = [NSAlert new];
        alert.messageText = T(@"Brightness Sync is unavailable");
        alert.informativeText = T(@"Couldn’t access the built-in keyboard or display on this Mac.");
        [alert runModal];
        [NSApp terminate:nil];
        return;
    }
    _icon = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    _icon.button.image = [NSImage imageWithSystemSymbolName:@"keyboard" accessibilityDescription:@"Brightness Sync"];
    NSMenu *menu = [NSMenu new];
    menu.delegate = self;
    _status = [menu addItemWithTitle:@"Brightness Sync" action:nil keyEquivalent:@""];
    [menu addItem:NSMenuItem.separatorItem];
    _syncItem = [menu addItemWithTitle:T(@"Sync Keyboard Backlight") action:@selector(toggleSync:) keyEquivalent:@""];
    _loginItem = [menu addItemWithTitle:T(@"Launch at Login") action:@selector(toggleLogin:) keyEquivalent:@""];
    _syncItem.target = self;
    _loginItem.target = self;
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:T(@"Quit Brightness Sync") action:@selector(terminate:) keyEquivalent:@"q"];
    _icon.menu = menu;
    [self setSyncEnabled:![NSUserDefaults.standardUserDefaults boolForKey:@"Paused"]];
}

- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    if (!_sync || [_sync restore]) return NSTerminateNow;
    NSAlert *alert = [NSAlert new];
    alert.messageText = T(@"Couldn’t restore keyboard brightness");
    alert.informativeText = T(@"You can adjust it manually in System Settings → Keyboard.");
    [alert addButtonWithTitle:T(@"Cancel")];
    [alert addButtonWithTitle:T(@"Quit")];
    return [alert runModal] == NSAlertFirstButtonReturn ? NSTerminateCancel : NSTerminateNow;
}
@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        App *delegate = [App new];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
