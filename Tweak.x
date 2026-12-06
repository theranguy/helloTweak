#import <objc/runtime.h>

// Our own declarations, so the compiler knows these methods exist
@interface SBAwayDateView : UIView
- (void)updateClock;
- (void)hello_startTimer;
- (void)hello_stopTimer;
- (void)hello_tick;
@end

@interface SBAwayLockBar : UIView
@end

static NSString *const kPrefsPath = @"/var/mobile/Library/Preferences/com.theranguy.hellotweak.plist";
static char kTimerKey;
static NSDateFormatter *sFormatter;
static BOOL sApplied = NO;   // are we currently showing our seconds text?

static NSDictionary *loadPrefs(void) {
    return [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
}

// One-time diagnostic: what does TPLockTextView expose?
static void dumpClassOnce(const char *name) {
    static BOOL done = NO;
    if (done) return;
    done = YES;
    Class c = objc_getClass(name);
    if (!c) { NSLog(@"[HelloTweak] class %s not found", name); return; }
    for (Class k = c; k && k != [UIView class]; k = class_getSuperclass(k)) {
        NSLog(@"[HelloTweak] == %s", class_getName(k));
        unsigned int n = 0;
        Method *m = class_copyMethodList(k, &n);
        for (unsigned int i = 0; i < n; i++) {
            NSLog(@"[HelloTweak]   - %s  %s", sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
        }
        free(m);
    }
}

static UIView *findLockText(UIView *v) {
    if ([NSStringFromClass([v class]) isEqualToString:@"TPLockTextView"]) return v;
    for (UIView *s in v.subviews) {
        UIView *r = findLockText(s);
        if (r) return r;
    }
    return nil;
}

static void applySliderScale(UIView *bar) {
    UIView *textView = findLockText(bar);
    if (!textView) return;
    id scaleObj = [loadPrefs() objectForKey:@"SliderTextScale"];
    CGFloat scale = scaleObj ? [scaleObj floatValue] : 1.0f;
    scale = MAX(0.6f, MIN(1.6f, scale));
    if (fabs(textView.transform.a - scale) > 0.001) {
        textView.transform = CGAffineTransformMakeScale(scale, scale);
    }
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

// Lock slider: custom text (empty = stock) and a user-set text size
%hook SBAwayLockBar

- (void)setLabel:(id)label {
    NSString *custom = [loadPrefs() objectForKey:@"SliderText"];
    if ([label isKindOfClass:[NSString class]] &&
        [custom isKindOfClass:[NSString class]] && custom.length > 0) {
        %orig(custom);
    } else {
        %orig;
    }
    // The lock screen clears and recreates the text view, so scale it after every set
    applySliderScale(self);
    dumpClassOnce("TPLockTextView");
}

%end
