#import "Device.h"
#import <IOKit/IOKitLib.h>
#import <IOKit/ps/IOPowerSources.h>
#import <dispatch/dispatch.h>
#import <notify.h>
#import <signal.h>

// Private IOKit interfaces. See docs/design.md for limitations.
extern CFTypeRef IOPSCopyPowerSourcesByType(int);
extern IOReturn IOPSCreatePowerSource(void **);
extern IOReturn IOPSSetPowerSourceDetails(void *, CFDictionaryRef);
extern IOReturn IOPSReleasePowerSource(void *);

static NSArray *snapshot(void) {
    CFTypeRef blob = IOPSCopyPowerSourcesByType(4); // Accessories only
    if (!blob) return nil;
    NSArray *list = CFBridgingRelease(IOPSCopyPowerSourcesList(blob));
    CFRelease(blob);
    return list;
}

// Read metadata only during discovery. No key or pointer events are opened.
static NSArray *hidDevices(void) {
    NSMutableArray *devices = [NSMutableArray array];
    io_iterator_t iterator;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOHIDDevice"),
                                     &iterator) != KERN_SUCCESS) return devices;
    io_object_t service;
    while ((service = IOIteratorNext(iterator))) {
        NSMutableDictionary *entry = [NSMutableDictionary dictionary];
        for (NSString *key in @[@"Product", @"VendorID", @"ProductID", @"DeviceUsagePairs"]) {
            id v = CFBridgingRelease(IORegistryEntryCreateCFProperty(
                service, (__bridge CFStringRef)key, NULL, 0));
            if (v) entry[key] = v;
        }
        [devices addObject:entry];
        IOObjectRelease(service);
    }
    IOObjectRelease(iterator);
    return devices;
}

static int selectDevice(NSString *path) {
    NSArray *list = candidates(snapshot());
    if (!list.count) {
        fprintf(stderr, "No unique Bluetooth keyboard battery found. Wake the mouse and retry.\n");
        return 1;
    }
    NSArray *hid = hidDevices();
    int index = 0;
    for (NSDictionary *device in list) {
        BOOL both = NO;
        for (NSDictionary *p in hid) if (compositeHID(p, device)) both = YES;
        NSString *name = [[device[@"Name"] componentsSeparatedByCharactersInSet:
            NSCharacterSet.controlCharacterSet] componentsJoinedByString:@" "];
        printf("%d. %s  [%s]  VID %s  PID %s  %s\n", ++index, name.UTF8String,
               [device[@"Transport Type"] UTF8String],
               [[device[@"Vendor ID"] description] UTF8String] ?: "-",
               [[device[@"Product ID"] description] UTF8String] ?: "-",
               both ? "mouse + keyboard HID" : "unverified");
    }
    if (!path) return 0;
    printf("Select your MOUSE only. Enter its number or press Return to cancel: ");
    fflush(stdout);
    char line[32];
    if (!fgets(line, sizeof line, stdin)) return 1;
    char *end;
    long choice = strtol(line, &end, 10);
    if (*end != '\n' || choice < 1 || choice > index) return 1;
    NSData *data = [NSJSONSerialization dataWithJSONObject:list[choice-1]
                            options:NSJSONWritingPrettyPrinted error:NULL];
    if (![data writeToFile:path options:NSDataWritingWithoutOverwriting error:NULL]) {
        fprintf(stderr, "Cannot create a new configuration at this path.\n");
        return 1;
    }
    return 0;
}

// All mutable state belongs to the main queue. Reserve a slot before reconnect.
static void *slot;
static NSDictionary *target, *last;
static dispatch_source_t term;

static void reserve(void) {
    if (IOPSCreatePowerSource(&slot) || !slot) exit(1);
}

static void refresh(void) {
    @autoreleasepool {
        NSArray *list = snapshot();
        if (!list) return;
        NSDictionary *real = original(list, target);
        switch (changeFor(last, real)) {
            case NoChange: return; // Includes our own publication notifications.
            case Withdraw:
                last = nil;
                IOPSReleasePowerSource(slot);
                slot = NULL;
                reserve();
                return;
            case Publish:
                if (IOPSSetPowerSourceDetails(slot, (__bridge CFDictionaryRef)mouseCopy(real))) {
                    IOPSReleasePowerSource(slot);
                    exit(2);
                }
                last = [real copy];
                return;
        }
    }
}

static void run(void) {
    signal(SIGTERM, SIG_IGN);
    term = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGTERM, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(term, ^{
        if (slot) IOPSReleasePowerSource(slot);
        exit(0);
    });
    dispatch_resume(term);
    const char *names[] = {"com.apple.system.accpowersources.attach",
                           "com.apple.system.accpowersources.timeremaining",
                           "com.apple.system.accpowersources.source"};
    for (int i = 0; i < 3; i++) {
        int token;
        if (notify_register_dispatch(names[i], &token, dispatch_get_main_queue(),
                                     ^(int unused){ (void)unused; refresh(); }) != NOTIFY_STATUS_OK) exit(3);
    }
    reserve();
    refresh();
    dispatch_main();
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc == 2 && !strcmp(argv[1], "list")) return selectDevice(nil);
        if (argc == 3 && !strcmp(argv[1], "select"))
            return selectDevice([NSString stringWithUTF8String:argv[2]]);
        if (argc == 3 && (!strcmp(argv[1], "run") || !strcmp(argv[1], "check"))) {
            NSData *data = [NSData dataWithContentsOfFile:[NSString stringWithUTF8String:argv[2]]];
            id config = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
            if ([config isKindOfClass:NSDictionary.class]) target = identity(config);
            if (!target || ![target isEqual:config]) {
                fprintf(stderr, "Invalid device configuration.\n");
                return 1;
            }
            if (!strcmp(argv[1], "check")) {
                NSDictionary *real = original(snapshot(), target);
                if (!real) { puts("Disconnected or ambiguous."); return 1; }
                printf("Matched. Keyboard -> Mouse, capacity %d (dry run)\n",
                       [real[@"Current Capacity"] intValue]);
                return 0;
            }
            run();
        }
        fprintf(stderr, "Usage: BatteryIconFix list | select FILE | check FILE | run FILE\n");
        return 1;
    }
}
