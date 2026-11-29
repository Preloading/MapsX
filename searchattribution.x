    #import <execinfo.h>
#import <mach-o/dyld.h>
#import "Protobufs.h"

// %hook GEOCountryConfiguration

// - (id)defaultForKey:(NSString *)key defaultValue:(id)defaultValue {
//     Class GEOResourcesClass = objc_getClass("GEOResources");
//     if ([key isEqualToString:@"GEOVoltaireSearchAttributionManifestURL"]) {
//         NSString *value = objc_getAssociatedObject(GEOResourcesClass, @"searchAttributionManifestURL");
//         if (value) {
//             return [value stringByReplacingOccurrencesOfString:@"https://" withString:@"http://"];
//         }
//     }
//     else if ([key isEqualToString:@"GEOLocalizedCategoriesURL"]) {
//         NSString *value = objc_getAssociatedObject(GEOResourcesClass, @"localizedCategoryURL");
//         if (value) {
//             return [value stringByReplacingOccurrencesOfString:@"https://" withString:@"http://"];
//         }
//     }
//     return %orig;
// }

// %end

// %hook GEOResources

// -(void)dealloc {
//     objc_setAssociatedObject(GEOResourcesClass, @"searchAttributionManifestURL", nil, OBJC_ASSOCIATION_RETAIN);
//     objc_setAssociatedObject(GEOResourcesClass, @"localizedCategoryURL", nil, OBJC_ASSOCIATION_RETAIN);
//     %orig;
// }

// -(void)writeTo:(PBDataWriter*)writer {
//     if ([writer isKindOfClass:[PBDataWriter class]]) {      
//         NSString *searchAttributionManifestURL = objc_getAssociatedObject(GEOResourcesClass, @"searchAttributionManifestURL");
//         NSString *localizedCategoryURL = objc_getAssociatedObject(GEOResourcesClass, @"localizedCategoryURL");
//         if (searchAttributionManifestURL != nil) {
//             [writer writeData:[searchAttributionManifestURL data] forTag:33];
//         }

//         if (localizedCategoryURL != nil) {
//             [writer writeData:[localizedCategoryURL data] forTag:55];
//         }
//     }

//     %orig; 
// }

// %end

%hook GEOResourceManifestServerRemoteProxy 

-(void)_handleMessage:(NSDictionary*)message xpcMessage:(id)xpcMessage {
    NSLog(@"message -> %@, xpcMessage -> %@, xpcMessageClass -> %@", message, xpcMessage, [xpcMessage class]);
    return %orig;
}
        
%end

%hookf(char, _GEOResourcesReadFrom, id self, PBDataReader *reader) {

intptr_t slide = _dyld_get_image_vmaddr_slide(0);
NSLog(@"ASLR Slide Offset: 0x%lx\n", (unsigned long)slide);
void *callstack[128];
int frames = backtrace(callstack, 128);
char **symbols = backtrace_symbols(callstack, frames);
NSMutableString *callstackString = [NSMutableString stringWithFormat:@"uwu >_<"];
for (int i = 0; i < frames; i++) {
  [callstackString appendFormat:@"%s\n", symbols[i]];
}
NSLog(@"%@", callstackString);
    // unsigned startPos = [reader position];
    // Class GEOResourcesClass = objc_getClass("GEOResources");
    // while ([reader hasMoreData] && ![reader hasError]) {
    //     unsigned short tag = 0;
    //     char type = 0;
    //     [reader readTag:&tag andType:&type];
    //     if (tag == 33) {
    //         NSString *value = [reader readString];
    //         if (value) objc_setAssociatedObject(GEOResourcesClass, @"searchAttributionManifestURL", value, OBJC_ASSOCIATION_RETAIN);
    //     } else if (tag == 55) {
    //         if (value) objc_setAssociatedObject(GEOResourcesClass, @"localizedCategoryURL", value, OBJC_ASSOCIATION_RETAIN);
    //     }
    //     else {
    //         [reader skipValueWithTag:tag andType:type];
    //     }
    // }
    // [reader setPosition:startPos];
    return %orig(self, reader);
}

%ctor {
    void *sym = MSFindSymbol(NULL, "_GEOResourcesReadFrom");
    %init(_GEOResourcesReadFrom=sym);
}