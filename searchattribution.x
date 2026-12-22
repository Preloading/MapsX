#import <execinfo.h>
#import <mach-o/dyld.h>
#import "Protobufs.h"

@interface GEOResourceManifestDownload : NSObject
-(id)resources;
@end

@interface GEOResourceManifestManager : NSObject
+(instancetype)sharedManager;
-(id)serverProxy;
-(void)getResourceManifestWithHandler:(void (^)(GEOResourceManifestDownload *, NSError *))handler;
@end

static BOOL fetchedManifest;

%hook GEOCountryConfiguration

// iOS 6
-(id)defaultForKey:(NSString *)key defaultValue:(id)defaultValue {
    if (!fetchedManifest) {
        fetchedManifest = YES; // so it doesn't do it every time the func is called
        [[NSClassFromString(@"GEOResourceManifestManager") sharedManager] getResourceManifestWithHandler:^(GEOResourceManifestDownload *download, NSError *err) {
            id resources = [download resources];
            objc_setAssociatedObject(self, @"searchAttributionManifestURL", objc_getAssociatedObject(resources, @"searchAttributionManifestURL"), OBJC_ASSOCIATION_RETAIN);
            objc_setAssociatedObject(self, @"localizedCategoryURL", objc_getAssociatedObject(resources, @"localizedCategoryURL"), OBJC_ASSOCIATION_RETAIN);
        }];
    }
    NSString *value = nil;
    BOOL isSearchKey = [key isEqualToString:@"GEOVoltaireSearchAttributionManifestURL"];
    if (isSearchKey || [key isEqualToString:@"GEOLocalizedCategoriesURL"]) {
        id proxy = [[NSClassFromString(@"GEOResourceManifestManager") sharedManager] serverProxy];
        if ([proxy isKindOfClass:NSClassFromString(@"GEOResourceManifestServerLocalProxy")]) {
            id resources = [(GEOResourceManifestDownload *)[proxy valueForKey:@"_resourceManifest"] resources];
            if (isSearchKey) value = objc_getAssociatedObject(resources, @"searchAttributionManifestURL");
            else value = objc_getAssociatedObject(resources, @"localizedCategoryURL");
        } else {
            if (isSearchKey) value = objc_getAssociatedObject(self, @"searchAttributionManifestURL");
            else value = objc_getAssociatedObject(self, @"localizedCategoryURL");
        }
    }
    if (value) return [value stringByReplacingOccurrencesOfString:@"https://" withString:@"http://"];
    return %orig;
}

// iOS 7
-(id)defaultForKey:(NSString *)key defaultValue:(id)defaultValue sourcePtr:(long long *)sourcePtr {
    if (!fetchedManifest) {
        fetchedManifest = YES; // so it doesn't do it every time the func is called
        [[NSClassFromString(@"GEOResourceManifestManager") sharedManager] getResourceManifestWithHandler:^(GEOResourceManifestDownload *download, NSError *err) {
            id resources = [download resources];
            objc_setAssociatedObject(self, @"searchAttributionManifestURL", objc_getAssociatedObject(resources, @"searchAttributionManifestURL"), OBJC_ASSOCIATION_RETAIN);
            objc_setAssociatedObject(self, @"localizedCategoryURL", objc_getAssociatedObject(resources, @"localizedCategoryURL"), OBJC_ASSOCIATION_RETAIN);
        }];
    }
    NSString *value = nil;
    BOOL isSearchKey = [key isEqualToString:@"GEOVoltaireSearchAttributionManifestURL"];
    if (isSearchKey || [key isEqualToString:@"GEOLocalizedCategoriesURL"]) {
        id proxy = [[NSClassFromString(@"GEOResourceManifestManager") sharedManager] serverProxy];
        if ([proxy isKindOfClass:NSClassFromString(@"GEOResourceManifestServerLocalProxy")]) {
            id resources = [(GEOResourceManifestDownload *)[proxy valueForKey:@"_resourceManifest"] resources];
            if (isSearchKey) value = objc_getAssociatedObject(resources, @"searchAttributionManifestURL");
            else value = objc_getAssociatedObject(resources, @"localizedCategoryURL");
        } else {
            if (isSearchKey) value = objc_getAssociatedObject(self, @"searchAttributionManifestURL");
            else value = objc_getAssociatedObject(self, @"localizedCategoryURL");
        }
    }
    if (value) return [value stringByReplacingOccurrencesOfString:@"https://" withString:@"http://"];
    return %orig;
}

%end

%hook GEOResources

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
    if (kCFCoreFoundationVersionNumber <= 847.27) { // ios 8 and later do this fine
        void *sym = MSFindSymbol(NULL, "_GEOResourcesReadFrom");
        %init(_GEOResourcesReadFrom=sym);
    }
}