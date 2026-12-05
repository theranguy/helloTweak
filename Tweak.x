#import <objc/runtime.h>

// Our own declarations, so the compiler knows the %new methods exist
@interface SBAwayDateView : UIView
- (void)hello_startTimer;
- (void)hello_stopTimer;
- (void)hello_tick;
@end

static char kTimerKey;
static NSDateFormatter *sFormatter;

static NSString *timeStringWithSeconds(void) {
    if (!sFormatter) sFormatter = [[NSDateFormatter alloc] init];
    NSLocale *loc = [NSLocale currentLocale];
    NSString *f = [NSDateFormatter dateFormatFromTemplate:@"jms" options:0 locale:loc];
    if (!f.length) f = @"HH:mm:ss";
    sFormatter.locale = loc;
    sFormatter.dateFormat = f;   // re-set each tick so a 12/24h change is picked up
    return [sFormatter stringFromDate:[NSDate date]];
}

static CGFloat const kClockScale = 0.85;   // tune: 1.0 = unchanged

static void applySeconds(id dateView) {
    Ivar iv = class_getInstanceVariable([dateView class], "_timeLabel");
    if (!iv) return;
    id label = object_getIvar(dateView, iv);
    if (!label) return;

    static CGFloat baseSize = 0;
    if ([label respondsToSelector:@selector(font)]) {
        UIFont *font = [label font];
        if (font) {
            if (baseSize == 0) {
                baseSize = font.pointSize;
                NSLog(@"[HelloTweak] clock font %@ size %.1f", font.fontName, baseSize);
            }
            CGFloat target = baseSize * kClockScale;
            if (fabs(font.pointSize - target) > 0.5) {
                [label setFont:[font fontWithSize:target]];
            }
        }
    } else {
        NSLog(@"[HelloTweak] label has no font getter");
    }

    [label setText:timeStringWithSeconds()];
}

static void applySeconds(id dateView) {
    Ivar iv = class_getInstanceVariable([dateView class], "_timeLabel");
    if (!iv) return;
    id label = object_getIvar(dateView, iv);
    if (label) [label setText:timeStringWithSeconds()];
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
    NSLog(@"[HelloTweak] timer started");
    applySeconds(self);
}

%new
- (void)hello_stopTimer {
    NSTimer *t = objc_getAssociatedObject(self, &kTimerKey);
    if (!t) return;
    [t invalidate];
    objc_setAssociatedObject(self, &kTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSLog(@"[HelloTweak] timer stopped");
}

%new
- (void)hello_tick {
    applySeconds(self);
}

%end
