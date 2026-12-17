#include <CoreGraphics/CoreGraphics.h>
#include <IOKit/hidsystem/IOLLEvent.h>
#include <signal.h>
#include <time.h>
#include <stdlib.h>
#include <unistd.h>

extern void count_key(unsigned code);
extern void flush_counts(void);
static CFMachPortRef tap;
static volatile sig_atomic_t stopping;

int today(void) {
    time_t now = time(NULL);
    struct tm t;
    localtime_r(&now, &t);
    return (1900+t.tm_year)*10000 + (1+t.tm_mon)*100 + t.tm_mday;
}

int modifier_down(int code, unsigned long long flags) {
    switch (code) {
        case 54: return !!(flags & NX_DEVICERCMDKEYMASK);
        case 55: return !!(flags & NX_DEVICELCMDKEYMASK);
        case 56: return !!(flags & NX_DEVICELSHIFTKEYMASK);
        case 60: return !!(flags & NX_DEVICERSHIFTKEYMASK);
        case 58: return !!(flags & NX_DEVICELALTKEYMASK);
        case 61: return !!(flags & NX_DEVICERALTKEYMASK);
        case 59: return !!(flags & NX_DEVICELCTLKEYMASK);
        case 62: return !!(flags & NX_DEVICERCTLKEYMASK);
        case 63: return !!(flags & kCGEventFlagMaskSecondaryFn);
        case 57: return 1; // Caps Lock toggles
        default: return 0;
    }
}

static CGEventRef receive(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void *ctx) {
    if (type == kCGEventTapDisabledByTimeout || type == kCGEventTapDisabledByUserInput) {
        CGEventTapEnable(tap, true);
        return event;
    }
    int code = CGEventGetIntegerValueField(event, kCGKeyboardEventKeycode);
    if ((type == kCGEventKeyDown && !CGEventGetIntegerValueField(event, kCGKeyboardEventAutorepeat))
        || (type == kCGEventFlagsChanged && modifier_down(code, CGEventGetFlags(event))))
        count_key(code);
    return event;
}

static void stop(int sig) { stopping = 1; }

int monitor(void) {
    const char *owner = getenv("KEYBOARD_WRAPPED_APP_PID");
    pid_t app_pid = owner ? (pid_t)strtol(owner, NULL, 10) : 0;
    if (!CGPreflightListenEventAccess() && !CGRequestListenEventAccess()) return 1;
    tap = CGEventTapCreate(kCGSessionEventTap, kCGHeadInsertEventTap,
        kCGEventTapOptionListenOnly, CGEventMaskBit(kCGEventKeyDown) |
        CGEventMaskBit(kCGEventFlagsChanged), receive, NULL);
    if (!tap) return 1;
    CFRunLoopSourceRef source = CFMachPortCreateRunLoopSource(NULL, tap, 0);
    CFRunLoopAddSource(CFRunLoopGetCurrent(), source, kCFRunLoopDefaultMode);
    signal(SIGINT, stop);
    signal(SIGTERM, stop);
    // A force-quit must not leave the menu bar app's child recording.
    while (!stopping && (!app_pid || getppid() == app_pid)) {
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 2, false);
        flush_counts();
    }
    CFRelease(source);
    CFRelease(tap);
    return 0;
}
