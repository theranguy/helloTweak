#import <objc/runtime.h>

// Our own declarations, so the compiler knows these classes and methods exist
@interface SBAwayDateView : UIView
- (void)updateClock;
- (void)hello_startTimer;
- (void)hello_stopTimer;
- (void)hello_tick;
@end

@interface SBAwayLockBar : UIView
@end

@interface TPLockTextView : UIView
@end

static NSString *const kPrefsPath = @"/var/mobile/Library/Preferences/com.theranguy.hellotweak.plist";
static char kTimerKey;
static NSDateFormatter *sFormatter;
static BOOL sApplied = NO;        // are we currently showing our seconds text?
static NSString *sLockLabel = nil;   // last non-empty stock label the lock bar was given

static NSDictionary *loadPrefs(void) {
    return [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
}

static NSString *timeStringWithSeconds(void) {
    if (!sFormatter) sFormatter = [[NSDateFormatter alloc] init];
    NSLocale *loc = [NSLocale currentLocale];
    NSString *f = [NSDateFormatter dateFormatFromTemplate:@"jms" options:0 locale:loc];
    if (!f.length) f = @"HH:mm:ss";
    sFormatter.locale = loc;
    sFormatter.dateFormat = f;   // re-set each tick so a 12/24h change is picked up
    return [sFormatter stringFromDate:[NSDate date]];
}

static void applySeconds(id dateView) {
    Ivar iv = class_getInstanceVariable([dateView class], "_timeLabel");
    if (!iv) return;
    UIView *label = object_getIvar(dateView, iv);
    if (!label) return;

    NSDictionary *prefs = loadPrefs();
    id enabledObj = [prefs objectForKey:@"ShowSeconds"];
    id scaleObj = [prefs objectForKey:@"ClockScale"];
    BOOL enabled = enabledObj ? [enabledObj boolValue] : YES;
    CGFloat scale = scaleObj ? [scaleObj floatValue] : 0.85f;
    scale = MAX(0.5f, MIN(1.0f, scale));

    if (!enabled) {
        if (sApplied) {
            // Switched off: undo our changes and let the stock clock redraw itself
            sApplied = NO;
            label.transform = CGAffineTransformIdentity;
            [(SBAwayDateView *)dateView updateClock];
        }
        return;
    }

    sApplied = YES;
    if (fabs(label.transform.a - scale) > 0.001) {
        label.transform = CGAffineTransformMakeScale(scale, scale);
    }
    [(id)label setText:timeStringWithSeconds()];
}

%hook SBAwayDateView

- (void)updateClock {
    %orig;
    if (objc_getAssociatedObject(self, &kTimerKey)) applySeconds(self);
}

- (void)setVisible:(BOOL)visible {
    %orig;
    if (visible) [self hello_startTimer]; else [self hello_stopTimer];
}

- (void)removeFromSuperview {
    [self hello_stopTimer];
    %orig;
}

%new
- (void)hello_startTimer {
    if (objc_getAssociatedObject(self, &kTimerKey)) return;
    NSTimer *t = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self
                                                selector:@selector(hello_tick)
                                                userInfo:nil repeats:YES];
    objc_setAssociatedObject(self, &kTimerKey, t, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    applySeconds(self);
}

%new
- (void)hello_stopTimer {
    NSTimer *t = objc_getAssociatedObject(self, &kTimerKey);
    if (!t) return;
    [t invalidate];
    objc_setAssociatedObject(self, &kTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%new
- (void)hello_tick {
    applySeconds(self);
}

%end

// The lock bar keeps seeing the stock label; we only remember what it is
%hook SBAwayLockBar

- (void)setLabel:(id)label {
    if ([label isKindOfClass:[NSString class]] && [(NSString *)label length] > 0) {
        sLockLabel = [(NSString *)label copy];
    }
    %orig;
}

%end

// Custom text and size are applied when a text view is created for the stock lock label
%hook TPLockTextView

- (id)initWithLabel:(id)label fontSize:(float)size trackWidthDelta:(float)delta {
    id newLabel = label;
    float newSize = size;
    BOOL isLockLabel = sLockLabel && [label isKindOfClass:[NSString class]] &&
                       [(NSString *)label isEqualToString:sLockLabel];
    if (isLockLabel) {
        NSDictionary *prefs = loadPrefs();
        NSString *custom = [prefs objectForKey:@"SliderText"];
        if ([custom isKindOfClass:[NSString class]] && custom.length > 0) {
            newLabel = custom;
        }
        id scaleObj = [prefs objectForKey:@"SliderTextScale"];
        float scale = scaleObj ? [scaleObj floatValue] : 1.0f;
        scale = MAX(0.6f, MIN(1.6f, scale));
        newSize = size * scale;
    }
    return %orig(newLabel, newSize, delta);
}

%end
