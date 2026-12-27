#import <Foundation/Foundation.h>
#import <math.h>

@protocol KeyboardBacklight
- (NSArray<NSNumber *> *)copyKeyboardBacklightIDs;
- (BOOL)isKeyboardBuiltIn:(uint64_t)keyboard;
- (float)brightnessForKeyboard:(uint64_t)keyboard;
- (BOOL)setBrightness:(float)value forKeyboard:(uint64_t)keyboard;
- (BOOL)isAutoBrightnessEnabledForKeyboard:(uint64_t)keyboard;
- (BOOL)enableAutoBrightness:(BOOL)enabled forKeyboard:(uint64_t)keyboard;
@end

static inline BOOL validLevel(float level) {
    return isfinite(level) && level >= 0 && level <= 1;
}

@interface Sync : NSObject
- (instancetype)initWithKeyboard:(id<KeyboardBacklight>)keyboard identifier:(uint64_t)identifier;
- (BOOL)update:(float)screen;
- (BOOL)restore;
@end
