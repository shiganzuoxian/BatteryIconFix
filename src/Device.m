#import "Device.h"

// Persist only model information. Never save addresses or transient source IDs.
NSDictionary *identity(NSDictionary *source) {
    id name = source[@"Name"], transport = source[@"Transport Type"];
    if (![name isKindOfClass:NSString.class] || ![name length] ||
        ![transport isKindOfClass:NSString.class] || ![transport hasPrefix:@"Bluetooth"])
        return nil;
    NSMutableDictionary *result = [@{@"Name":name, @"Transport Type":transport} mutableCopy];
    for (NSString *key in @[@"Vendor ID", @"Product ID"]) {
        id value = source[key];
        if (!value) continue;
        if (![value isKindOfClass:NSNumber.class]) return nil;
        result[key] = value;
    }
    return [result copy];
}

BOOL compositeHID(NSDictionary *p, NSDictionary *device) {
    if (![p[@"Product"] isEqual:device[@"Name"]]) return NO;
    if (device[@"Vendor ID"] && ![p[@"VendorID"] isEqual:device[@"Vendor ID"]]) return NO;
    if (device[@"Product ID"] && ![p[@"ProductID"] isEqual:device[@"Product ID"]]) return NO;
    BOOL keyboard = NO, mouse = NO;
    for (NSDictionary *pair in p[@"DeviceUsagePairs"]) {
        if (![pair[@"DeviceUsagePage"] isEqual:@1]) continue;
        keyboard |= [pair[@"DeviceUsage"] isEqual:@6];
        mouse |= [pair[@"DeviceUsage"] isEqual:@2];
    }
    return keyboard && mouse;
}

static BOOL eligible(NSDictionary *d) {
    return [d[@"Accessory Category"] isEqual:@"Keyboard"] &&
           [d[@"Power Source ID"] isKindOfClass:NSNumber.class] &&
           [d[@"Current Capacity"] isKindOfClass:NSNumber.class];
}

NSDictionary *original(NSArray *sources, NSDictionary *device) {
    NSDictionary *found = nil;
    for (NSDictionary *entry in sources) {
        if (!eligible(entry) || ![identity(entry) isEqual:device]) continue;
        if (found) return nil; // Two indistinguishable devices. Fail closed.
        found = entry;
    }
    return found;
}

NSArray *candidates(NSArray *sources) {
    NSMutableArray *result = [NSMutableArray array];
    for (NSDictionary *d in sources) {
        NSDictionary *key = identity(d);
        if (key && eligible(d) && original(sources, key)) [result addObject:key];
    }
    return result;
}

NSDictionary *mouseCopy(NSDictionary *source) {
    NSMutableDictionary *copy = [source mutableCopy];
    copy[@"Accessory Category"] = @"Mouse";
    return [copy copy];
}

Change changeFor(NSDictionary *previous, NSDictionary *current) {
    if (previous == current || [previous isEqual:current]) return NoChange;
    return current ? Publish : Withdraw;
}
