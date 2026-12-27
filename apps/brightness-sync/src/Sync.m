#import "Sync.h"

@implementation Sync {
    id<KeyboardBacklight> _keyboard;
    uint64_t _identifier;
    float _saved;
    BOOL _automatic;
    BOOL _pending;
}

- (instancetype)initWithKeyboard:(id<KeyboardBacklight>)keyboard identifier:(uint64_t)identifier {
    if ((self = [super init])) {
        _keyboard = keyboard;
        _identifier = identifier;
    }
    return self;
}

- (BOOL)update:(float)screen {
    if (!validLevel(screen)) return NO;
    if (screen > 0) return [self restore];

    float current = [_keyboard brightnessForKeyboard:_identifier];
    if (!validLevel(current)) return NO;
    if (current == 0) return YES;

    // An ambient light adjustment while dark must not replace the original level.
    if (!_pending) {
        _saved = current;
        _automatic = [_keyboard isAutoBrightnessEnabledForKeyboard:_identifier];
    }
    if (![_keyboard setBrightness:0 forKeyboard:_identifier]) return NO;
    _pending = YES;
    return YES;
}

- (BOOL)restore {
    if (!_pending) return YES;
    float current = [_keyboard brightnessForKeyboard:_identifier];
    if (!validLevel(current)) return NO;
    // Respect a nonzero level already chosen by the user or macOS.
    if (current == 0 && ![_keyboard setBrightness:_saved forKeyboard:_identifier]) return NO;
    if (_automatic && ![_keyboard isAutoBrightnessEnabledForKeyboard:_identifier] &&
        ![_keyboard enableAutoBrightness:YES forKeyboard:_identifier]) return NO;
    _pending = NO;
    return YES;
}
@end
