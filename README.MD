# Lock Screen Tweaks (HelloTweak)

A MobileSubstrate tweak for jailbroken iOS 6 that changes two things on the lock screen, with a native Settings pane to control both:

- **Seconds on the clock.** The lock screen time ticks every second, with an adjustable size.
- **Custom unlock slider text.** Replace "slide to unlock" with your own text and size, or leave the field empty for the stock text.

Developed and tested on an **iPhone 4S running iOS 6.1.3**. Class names and behavior come from a class-dump of that exact version, so other iOS versions or devices may differ. They are untested.

## Requirements

- Jailbroken iOS 6.x device (tested: iPhone 4S, 6.1.3)
- MobileSubstrate (`mobilesubstrate >= 0.9.5000`)
- PreferenceLoader (for the Settings pane)

## Install

Build the package (see below) and copy the `.deb` to the device:

    dpkg -i com.theranguy.hellotweak_*.deb
    killall SpringBoard

Or, with `THEOS_DEVICE_IP` set, run `make package install`.

## Settings

Settings > **Lock Screen Tweaks**:

| Setting | Key | Range | Default |
|---|---|---|---|
| Show seconds | `ShowSeconds` | on / off | on |
| Clock size | `ClockScale` | 0.5 – 1.0 | 0.85 |
| Slider text | `SliderText` | any text, empty = stock | empty |
| Slider text size | `SliderTextScale` | 0.6 – 1.6 | 1.0 |

Values are stored in `/var/mobile/Library/Preferences/com.theranguy.hellotweak.plist` and read by the tweak, so there is no notification plumbing. - **Clock settings (Show seconds, Clock size)** change live while the lock screen is showing.
- **Slider text and slider text size:** after changing them, tap back out of the Lock Screen Tweaks pane (to the main Settings list), then lock the phone. The new value takes effect from that lock.

No respring is needed for either.

## How it works

All class names come from `class-dump` of SpringBoard on iOS 6.1.3.

**Clock (`SBAwayDateView`)**
- The stock clock only refreshes once a minute. The tweak starts a 1-second `NSTimer` in `setVisible:YES` and stops it in `setVisible:NO` and `removeFromSuperview`, so nothing ticks while the screen is off.
- Each tick it writes a time string with seconds into the `_timeLabel` ivar (a `TPLCDTextView`, read with the ObjC runtime). The format comes from `dateFormatFromTemplate:@"jms"`, so it follows the 12/24h setting.
- `TPLCDTextView` has `setFont:` but no `font` getter, so the size is changed with a view transform instead of the font.
- Switching "Show seconds" off resets the transform and calls the original `updateClock`, which restores the stock clock.

**Slider text (`TPLockTextView`)**
- The slider label is a `TPLockTextView`, which has no text or font setters. It takes its label and font size once, in `initWithLabel:fontSize:trackWidthDelta:`, so that is the method we hook (both arguments after `label` are floats, per the type encoding).
- `SBAwayLockBar -setLabel:` is hooked only to remember the stock label string. The init hook swaps in the custom text and size when the incoming label equals that string.

**Things that did not work (so you don't repeat them)**
- Replacing the label inside `SBAwayLockBar -setLabel:` made the text shrink on every lock (21, 11, 6, 3, 1, 0 pt). Keeping the lock bar's label unchanged and substituting in the init hook fixed it. I never found out why the lock screen reacts that way.
- Tracking "are we inside `setLabel:`" with a flag does not work, because the text view is not created inside that call.
- A view transform on the slider text came out clipped and blurry, because the view draws into a cached bitmap. Scaling the font size at creation avoids that.

**Caveats**
- Any other `TPLockTextView` created with exactly the same string as the stock lock label would also be replaced.
- Class-dump names and method encodings are from 6.1.3 only.

## Building

Built on Windows with WSL2 (Ubuntu) and [Theos](https://theos.dev), targeting `armv7`, SDK 9.3 with a 6.0 deployment target. The Makefiles contain:

    ARCHS = armv7
    TARGET := iphone:clang:9.3:6.0
    _THEOS_PLATFORM_DPKG_DEB_COMPRESSION = gzip

The `gzip` line matters: iOS 6's dpkg can't read xz or zstd packages.

### SDK patches

The 9.3 SDK from `theos/sdks` has incomplete link stubs for armv7, so the build needs:

- Copy `usr/lib/system/liblaunch.tbd` from the iPhoneOS 10.3 SDK into the 9.3 SDK (the 9.3 `libSystem.tbd` lists it but doesn't ship it).
- `-Wl,-U,_memset` in `HelloTweak_LDFLAGS` and the prefs bundle's `LDFLAGS` (`_memset` is missing from the 9.3 stubs).
- Avoid `strcmp` and similar C calls in the tweak code (`_strcmp` is missing from the stubs too), or add a matching `-U` flag.

### Preferences bundle

The Theos `Preferences` headers use iOS 11+ `API_AVAILABLE` macros that the 9.3 SDK lacks. In `HelloTweakPrefs/HTRootListController.h` these macros are defined empty before the import, and the bundle's Makefile sets `-fno-modules` and `USE_MODULES = 0` (a module build ignores macros defined in your own files).

### Other notes

- `make clean` after moving or swapping source files, otherwise stale objects can break the link.
- The tweak source is `Tweak.x`, not `.xm`. Objective-C++ pulled in `___gxx_personality_sj0`, which didn't link.
- On a very new Ubuntu, the Theos installer may fail on `libxml2` (renamed `libxml2-16`). Patch the package name in a local copy of `install-theos`.
- Newer OpenSSH refuses the old sshd on the device. In `~/.ssh/config`:

        Host iphone
            HostName <device ip>
            User root
            HostKeyAlgorithms +ssh-rsa
            KexAlgorithms +diffie-hellman-group1-sha1
            Ciphers +aes128-cbc

  Then `export THEOS_DEVICE_IP=iphone` and `export THEOS_DEVICE_USER=root`.

## Troubleshooting

- **SpringBoard crash loop after install:** hold Volume Up during respring for Safe Mode, then remove the tweak over SSH:

      rm /Library/MobileSubstrate/DynamicLibraries/HelloTweak.*
      killall SpringBoard

- **Settings row missing:** check that PreferenceLoader is installed and that `/Library/PreferenceBundles/HelloTweakPrefs.bundle` and `/Library/PreferenceLoader/Preferences/HelloTweakPrefs.plist` exist, then `killall Preferences`.
- **Debugging:** install `syslogd` from Cydia, then read `/var/log/syslog` for `NSLog` output.
