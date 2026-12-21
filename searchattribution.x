#import <execinfo.h>
#import <mach-o/dyld.h>
#import "Protobufs.h"

%hook GEOCountryConfiguration

-(id)defaultForKey:(NSString *)key defaultValue:(id)defaultValue {
    if ([key isEqualToString:@"GEOVoltaireSearchAttributionManifestURL"] || [key isEqualToString:@"GEOLocalizedCategoriesURL"]) {
        NSData *manifestFile = [NSData dataWithContentsOfFile:@"/private/var/mobile/Library/Caches/GeoServices/ResourceManifest.pbd"];
        if (manifestFile) {
            NSData *resourcesData = nil;
            PBDataReader *fileReader = [[PBDataReader alloc] initWithData:manifestFile];
            while (!resourcesData && [fileReader hasMoreData] && ![fileReader hasError]) {
                unsigned short tag = 0;
                char type = 0;
                [fileReader readTag:&tag andType:&type];
                if (tag == 1 && type == 2) resourcesData = [fileReader readData];
                else [fileReader skipValueWithTag:tag andType:type];
            }
            NSString *value = nil;
            PBDataReader *resourcesReader = [[PBDataReader alloc] initWithData:resourcesData];
            while (resourcesData && !value && [resourcesReader hasMoreData] && ![resourcesReader hasError]) {
                unsigned short tag = 0;
                char type = 0;
                [resourcesReader readTag:&tag andType:&type];
                if (type == 2 && ((tag == 33 && [key isEqualToString:@"GEOVoltaireSearchAttributionManifestURL"]) || (tag == 55 && [key isEqualToString:@"GEOLocalizedCategoriesURL"]))) value = [resourcesReader readString];
                else [resourcesReader skipValueWithTag:tag andType:type];
            }
            if (value) return [value stringByReplacingOccurrencesOfString:@"https://" withString:@"http://"];
        }
    }
    return %orig;
}

-(id)defaultForKey:(NSString *)key defaultValue:(id)defaultValue sourcePtr:(long long *)sourcePtr {
    if ([key isEqualToString:@"GEOVoltaireSearchAttributionManifestURL"] || [key isEqualToString:@"GEOLocalizedCategoriesURL"]) {
        NSData *manifestFile = [NSData dataWithContentsOfFile:@"/private/var/mobile/Library/Caches/GeoServices/ResourceManifest.pbd"];
        if (manifestFile) {
            NSData *resourcesData = nil;
            PBDataReader *fileReader = [[PBDataReader alloc] initWithData:manifestFile];
            while (!resourcesData && [fileReader hasMoreData] && ![fileReader hasError]) {
                unsigned short tag = 0;
                char type = 0;
                [fileReader readTag:&tag andType:&type];
                if (tag == 1 && type == 2) resourcesData = [fileReader readData];
                else [fileReader skipValueWithTag:tag andType:type];
            }
            NSString *value = nil;
            PBDataReader *resourcesReader = [[PBDataReader alloc] initWithData:resourcesData];
            while (resourcesData && !value && [resourcesReader hasMoreData] && ![resourcesReader hasError]) {
                unsigned short tag = 0;
                char type = 0;
                [resourcesReader readTag:&tag andType:&type];
                if (type == 2 && ((tag == 33 && [key isEqualToString:@"GEOVoltaireSearchAttributionManifestURL"]) || (tag == 55 && [key isEqualToString:@"GEOLocalizedCategoriesURL"]))) value = [resourcesReader readString];
                else [resourcesReader skipValueWithTag:tag andType:type];
            }
            if (value) return [value stringByReplacingOccurrencesOfString:@"https://" withString:@"http://"];
        }
    }
    return %orig;
}

%end

%hook GEOResources

-(void)dealloc {
    objc_setAssociatedObject(self, @"searchAttributionManifestURL", nil, OBJC_ASSOCIATION_RETAIN);
    objc_setAssociatedObject(self, @"localizedCategoryURL", nil, OBJC_ASSOCIATION_RETAIN);
    %orig;
}


-(void)writeTo:(PBDataWriter*)writer {
    %orig;
    NSString *searchAttributionManifestURL = objc_getAssociatedObject(self, @"searchAttributionManifestURL");
    NSString *localizedCategoryURL = objc_getAssociatedObject(self, @"localizedCategoryURL");

    if (searchAttributionManifestURL) {
        [writer writeString:searchAttributionManifestURL forTag:33];
    }

    if (localizedCategoryURL) {
        [writer writeString:localizedCategoryURL forTag:55];
    }
}

%end

// this intercepts the apps (Maps) communications with geod
// %hook GEOResourceManifestServerRemoteProxy 

// -(void)_handleMessage:(NSDictionary*)message xpcMessage:(id)xpcMessage {
//     NSLog(@"message -> %@, xpcMessage -> %@, xpcMessageClass -> %@", message, xpcMessage, [xpcMessage class]);
//     return %orig;
// }
        
// %end

%hookf(char, _GEOResourcesReadFrom, id resources, PBDataReader *reader) {
    unsigned startPos = [reader position];
    while ([reader hasMoreData] && ![reader hasError]) {
        unsigned short tag = 0;
        char type = 0;
        [reader readTag:&tag andType:&type];
        if (tag == 33) {
            NSString *value = [reader readString];
            if (value) objc_setAssociatedObject(resources, @"searchAttributionManifestURL", value, OBJC_ASSOCIATION_RETAIN);
        } else if (tag == 55) {
            NSString *value = [reader readString];
            if (value) objc_setAssociatedObject(resources, @"localizedCategoryURL", value, OBJC_ASSOCIATION_RETAIN);
        }
        else {
            [reader skipValueWithTag:tag andType:type];
        }
    }
    [reader setPosition:startPos];
    return %orig(resources, reader);
}

%ctor {
    void *sym = MSFindSymbol(NULL, "_GEOResourcesReadFrom");
    %init(_GEOResourcesReadFrom=sym);
}