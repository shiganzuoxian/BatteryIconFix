#import <Foundation/Foundation.h>

NSDictionary *identity(NSDictionary *source);
BOOL compositeHID(NSDictionary *properties, NSDictionary *device);
NSArray *candidates(NSArray *sources);
NSDictionary *original(NSArray *sources, NSDictionary *device);
NSDictionary *mouseCopy(NSDictionary *source);

typedef NS_ENUM(int, Change) { NoChange, Publish, Withdraw };
Change changeFor(NSDictionary *previous, NSDictionary *current);
