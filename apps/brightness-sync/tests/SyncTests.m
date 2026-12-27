#import "Sync.h"
#include <assert.h>

@interface Keyboard : NSObject <KeyboardBacklight>
@property float level;
@property BOOL automatic, fail;
@property int writes;
@end

@implementation Keyboard
- (NSArray *)copyKeyboardBacklightIDs { return @[@1]; }
- (BOOL)isKeyboardBuiltIn:(uint64_t)i { return i == 1; }
- (float)brightnessForKeyboard:(uint64_t)i { assert(i == 1); return _level; }
- (BOOL)setBrightness:(float)value forKeyboard:(uint64_t)i {
    assert(i == 1);
    if (_fail) return NO;
    _level = value;
    _writes++;
    _automatic = NO;
    return YES;
}
- (BOOL)isAutoBrightnessEnabledForKeyboard:(uint64_t)i { return _automatic; }
- (BOOL)enableAutoBrightness:(BOOL)enabled forKeyboard:(uint64_t)i {
    _automatic = enabled;
    return YES;
}
@end

int main(void) {
    @autoreleasepool {
        Keyboard *kb = [Keyboard new];
        Sync *sync = [[Sync alloc] initWithKeyboard:kb identifier:1];
        kb.level = 0.6f;
        kb.automatic = YES;
        assert([sync update:0.01] && kb.writes == 0);
        assert([sync update:0] && kb.level == 0);
        assert([sync update:0] && kb.writes == 1);
        kb.level = 0.2f;
        assert([sync update:0] && kb.level == 0);
        assert([sync update:0.1] && kb.level == 0.6f && kb.automatic);
        assert([sync update:1] && kb.writes == 3);

        kb.level = 0;
        assert([sync update:0] && [sync update:1] && kb.writes == 3);
        kb.level = 0.3f;
        kb.automatic = NO;
        assert([sync update:0] && [sync restore] && kb.level == 0.3f && !kb.automatic);
        assert(![sync update:NAN] && kb.level == 0.3f);
        kb.fail = YES;
        assert(![sync update:0] && kb.level == 0.3f);
        kb.fail = NO;
        assert([sync update:0]);
        kb.fail = YES;
        assert(![sync restore]);
        kb.fail = NO;
        assert([sync restore] && kb.level == 0.3f);
        assert([sync update:0]);
        kb.level = 0.8f;
        assert([sync restore] && kb.level == 0.8f);
        puts("Sync tests passed.");
    }
}
