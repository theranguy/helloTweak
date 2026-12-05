%hook SBAwayLockBar

- (void)setLabel:(id)label {
    NSLog(@"[HelloTweak] setLabel: %@ (class %@)", label, [label class]);
    %orig(@"slide to hack");
}

%end
