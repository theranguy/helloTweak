#import <objc/runtime.h>

static void dumpClass(const char *name) {
    Class c = objc_getClass(name);
    if (!c) {
        NSLog(@"[HelloTweak] class %s not found", name);
        return;
    }
    NSLog(@"[HelloTweak] %s image: %s", name, class_getImageName(c) ?: "(null)");
    for (Class k = c; k && k != [UIView class]; k = class_getSuperclass(k)) {
        NSLog(@"[HelloTweak] == %s", class_getName(k));
        unsigned int n = 0;
        Method *m = class_copyMethodList(k, &n);
        for (unsigned int i = 0; i < n; i++) {
            NSLog(@"[HelloTweak]   - %s", sel_getName(method_getName(m[i])));
        }
        free(m);
    }
}

%hook SBAwayDateView

- (void)updateClock {
    %orig;
    NSLog(@"[HelloTweak] updateClock at %@", [NSDate date]);

    static BOOL dumped = NO;
    if (!dumped) {
        dumped = YES;
        dumpClass("TPLCDTextView");
    }
}

%end
