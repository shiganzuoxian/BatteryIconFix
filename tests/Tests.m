#import "Device.h"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        NSDictionary *raw = @{@"Name":@"Demo Mouse", @"Vendor ID":@12, @"Product ID":@34,
            @"Transport Type":@"Bluetooth LE", @"Accessory Category":@"Keyboard",
            @"Current Capacity":@0, @"Power Source ID":@123, @"Accessory Identifier":@"private"};
        NSDictionary *key = identity(raw);
        assert(key.count == 4 && !key[@"Accessory Identifier"]);
        assert([candidates(@[raw]).firstObject isEqual:key]);
        NSDictionary *copy = mouseCopy(raw);
        assert([copy[@"Accessory Category"] isEqual:@"Mouse"]);
        assert([raw[@"Accessory Category"] isEqual:@"Keyboard"]);
        assert([copy[@"Current Capacity"] isEqual:@0]);
        assert([copy[@"Power Source ID"] isEqual:raw[@"Power Source ID"]]);
        NSArray *pair = @[copy, raw];
        assert(original(pair, key) == raw);
        assert(!original(@[copy], key));
        assert(!original((@[raw,raw]), key));
        assert(!candidates((@[raw,raw])).count);
        assert(changeFor(nil,nil) == NoChange);
        assert(changeFor(nil,raw) == Publish);
        assert(changeFor(raw,[raw mutableCopy]) == NoChange);
        assert(changeFor(raw,nil) == Withdraw);
        NSMutableDictionary *next = [raw mutableCopy];
        next[@"Current Capacity"] = @70;
        assert(changeFor(raw,next) == Publish);
        next[@"Power Source ID"] = @456;
        assert(original(@[next], key) == next);
        next[@"Vendor ID"] = @99;
        assert(!original(@[next], key));
        next[@"Transport Type"] = @"USB";
        assert(!identity(next));
        assert(!identity(@{}));
        NSMutableDictionary *hid = [@{@"Product":@"Demo Mouse", @"VendorID":@12, @"ProductID":@34,
            @"DeviceUsagePairs":@[@{@"DeviceUsagePage":@1,@"DeviceUsage":@6},
                                  @{@"DeviceUsagePage":@1,@"DeviceUsage":@2}]} mutableCopy];
        assert(compositeHID(hid,key));
        hid[@"DeviceUsagePairs"] = @[hid[@"DeviceUsagePairs"][0]];
        assert(!compositeHID(hid,key));
        puts("Device selection, identity, HID, duplicate filtering and transitions passed.");
    }
}
