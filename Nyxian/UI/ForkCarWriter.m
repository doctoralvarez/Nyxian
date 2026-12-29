/*
 Fork doctoralvarez/Nyxian — ForkCarWriter version 1.0.0 (see ForkCarWriter.h for the changelog)
 CoreUI has no public header: its classes are found by name and their methods declared below.
*/

#import "ForkCarWriter.h"
#import <dlfcn.h>
#import <objc/message.h>

typedef struct { uint16_t identifier; uint16_t value; } ForkKeyToken;
/* CSIGenerator addMetrics: {edge top-left, edge bottom-right, image size}, as actool writes for an icon */
struct ForkMetrics { CGSize topLeft; CGSize bottomRight; CGSize imageSize; };

@interface NSObject (ForkCoreUIPrivate)
// CUICommonAssetStorage / CUIMutableCommonAssetStorage
- (id)initWithPath:(NSString *)path;
- (id)initWithPath:(NSString *)path forWriting:(BOOL)writing;
- (NSArray *)allAssetKeys;
- (const ForkKeyToken *)keyList;
- (void)setDeploymentPlatformVersion:(NSString *)v;
- (NSData *)assetForKey:(NSData *)key;
- (NSData *)keyFormatData;
- (unsigned int)storageVersion;
- (unsigned int)schemaVersion;
- (int)keySemantics;
- (unsigned int)colorSpaceID;
- (long long)deploymentPlatform;
- (NSString *)deploymentPlatformVersion;
- (NSString *)authoringTool;
- (const char *)versionString;
- (const char *)mainVersionString;
- (unsigned int)distilledInCoreUIVersion;
- (unsigned int)thinnedWithCoreUIVersion;
- (unsigned int)renditionCount;
- (NSArray *)allRenditionNames;
- (id)renditionNamesWithKeys;
- (NSData *)catalogGlobalData;
- (BOOL)setAsset:(NSData *)asset forKey:(NSData *)key;
- (BOOL)writeToDiskAndCompact:(BOOL)compact;
- (BOOL)writeToDisk;
- (const ForkKeyToken *)renditionKeyForName:(const char *)name hotSpot:(CGPoint *)hotSpot;
- (void)setRenditionKey:(const ForkKeyToken *)key hotSpot:(CGPoint)hotSpot forName:(const char *)name;
- (void)setKeyFormatData:(NSData *)data;
- (void)setStorageVersion:(unsigned int)v;
- (void)setSchemaVersion:(unsigned int)v;
- (void)setKeySemantics:(int)v;
- (void)setDeploymentPlatform:(NSString *)p;
- (NSString *)deploymentPlatformString;
- (void)setAuthoringTool:(NSString *)t;
- (void)setVersionString:(const char *)v;
- (void)setRenditionCount:(unsigned int)n;
- (void)setDistilledInCoreUIVersion:(unsigned int)v;
- (void)setAppearanceIdentifier:(unsigned short)ident forName:(NSString *)name;
- (NSDictionary *)appearances;
// CSIBitmapWrapper
- (id)initWithPixelWidth:(unsigned int)w pixelHeight:(unsigned int)h;
- (CGContextRef)bitmapContext;
- (void)setSourceAlphaInfo:(unsigned int)info;
- (void)addMetrics:(struct ForkMetrics)metrics;
// CSIGenerator
- (id)initWithCanvasSize:(CGSize)size sliceCount:(unsigned int)count layout:(short)layout;
- (void)addBitmap:(id)bitmap;
- (void)addSliceRect:(CGRect)rect;
- (void)setScaleFactor:(unsigned int)scale;
- (void)setExifOrientation:(int)o;
- (void)setOpacity:(double)o;
- (void)setBlendMode:(int)b;
- (void)setTemplateRenderingMode:(long long)m;
- (void)setIsFlippable:(BOOL)f;
- (void)setUtiType:(NSString *)uti;
- (void)setName:(NSString *)name;
- (NSData *)CSIRepresentationWithCompression:(BOOL)compress;
// CUICatalog
- (id)initWithURL:(NSURL *)url error:(NSError **)error;
- (NSArray *)allImageNames;
- (id)imageWithName:(NSString *)name scaleFactor:(double)scale;
- (NSArray *)imagesWithName:(NSString *)name;
- (CGImageRef)image;
- (id)iconImageWithName:(NSString *)name scaleFactor:(double)scale displayGamut:(unsigned long long)gamut layoutDirection:(long long)dir desiredSize:(CGSize)size;
@end

// The fixed part of a CSI rendition (the encoding CoreUI reports for _csiheader)
typedef struct __attribute__((packed)) {
    uint32_t tag, version, flags, width, height, scale, pixelFormat, colorSpace;
    uint32_t modtime;
    uint16_t layout, zero;
    char name[128];
    uint32_t infoLength;
    uint32_t bitmapCount;
} ForkCSIHeader;

static const uint32_t kForkARGB = 0x41524742; /* 'ARGB' */

@implementation ForkCarWriter

+ (BOOL)loadCoreUI {
#if TARGET_OS_OSX
    const char *paths[] = { "/System/Library/PrivateFrameworks/CoreUI.framework/CoreUI",
                            "/System/Library/PrivateFrameworks/CoreUI.framework/Versions/A/CoreUI" };
    for (int i = 0; i < 2; i++) if (dlopen(paths[i], RTLD_NOW)) return YES;
    return NO;
#else
    return dlopen("/System/Library/PrivateFrameworks/CoreUI.framework/CoreUI", RTLD_NOW) != NULL;
#endif
}

+ (nullable id)make:(NSString *)className {
    Class c = NSClassFromString(className);
    return c ? [c alloc] : nil;
}

+ (BOOL)header:(NSData *)csi into:(ForkCSIHeader *)h {
    if (csi.length < sizeof(ForkCSIHeader)) return NO;
    memcpy(h, csi.bytes, sizeof(ForkCSIHeader));
    return YES;
}

+ (NSString *)fourCC:(uint32_t)v {
    char s[5] = { (char)(v >> 24), (char)(v >> 16), (char)(v >> 8), (char)v, 0 };
    for (int i = 0; i < 4; i++) if (s[i] < 32 || s[i] > 126) s[i] = '.';
    return [NSString stringWithUTF8String:s];
}

+ (NSString *)hex:(NSData *)d max:(NSUInteger)max {
    NSMutableString *s = [NSMutableString string];
    const uint8_t *b = d.bytes;
    for (NSUInteger i = 0; i < MIN(d.length, max); i++) [s appendFormat:@"%02x", b[i]];
    if (d.length > max) [s appendString:@"…"];
    return s;
}

/// The attributes of the store's key format, in order
+ (NSArray<NSNumber *> *)attributesOf:(id)store {
    NSMutableArray *attrs = [NSMutableArray array];
    NSData *fmt = [store keyFormatData];
    if (fmt.length >= 12) {
        const uint32_t *w = fmt.bytes;
        for (uint32_t i = 0; i < w[2] && 12 + 4 * (i + 1) <= fmt.length; i++) [attrs addObject:@(w[3 + i])];
    }
    return attrs;
}

/// The bytes the store files a rendition under: one 16-bit value per key-format attribute (allAssetKeys gives
/// CUIRenditionKey objects, assetForKey: and setAsset:forKey: take these bytes)
+ (NSData *)keyData:(id)key attributes:(NSArray<NSNumber *> *)attrs {
    if ([key isKindOfClass:[NSData class]]) return key;
    NSMutableData *d = [NSMutableData dataWithLength:attrs.count * 2];
    uint16_t *out = d.mutableBytes;
    const ForkKeyToken *t = [key keyList];
    for (; t && t->identifier; t++) {
        NSUInteger i = [attrs indexOfObject:@(t->identifier)];
        if (i != NSNotFound) out[i] = t->value;
    }
    return d;
}

+ (NSString *)reportForCarAtPath:(NSString *)path {
    NSMutableArray<NSString *> *l = [NSMutableArray array];
    if (![self loadCoreUI]) return @"CoreUI not found";
    id store = [[self make:@"CUICommonAssetStorage"] initWithPath:path];
    if (!store) return [NSString stringWithFormat:@"CUICommonAssetStorage could not open %@", path];
    @try {
        [l addObject:[NSString stringWithFormat:@"file %@ (%llu bytes)", path.lastPathComponent,
                      [[[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil] fileSize]]];
        [l addObject:[NSString stringWithFormat:@"storageVersion %u schemaVersion %u keySemantics %d colorSpaceID %u renditionCount %u",
                      [store storageVersion], [store schemaVersion], [store keySemantics], [store colorSpaceID], [store renditionCount]]];
        [l addObject:[NSString stringWithFormat:@"deploymentPlatform %lld version %@ authoringTool %@",
                      [store deploymentPlatform], [store deploymentPlatformVersion], [store authoringTool]]];
        const char *vs = [store versionString];
        const char *mv = [store respondsToSelector:@selector(mainVersionString)] ? [store mainVersionString] : NULL;
        [l addObject:[NSString stringWithFormat:@"versionString %s mainVersionString %s distilled %u thinned %u",
                      vs ? vs : "-", mv ? mv : "-", [store distilledInCoreUIVersion], [store thinnedWithCoreUIVersion]]];
        NSData *fmt = [store keyFormatData];
        NSMutableArray *attrs = [NSMutableArray array];
        if (fmt.length >= 12) {
            const uint32_t *w = fmt.bytes;
            uint32_t n = w[2];
            for (uint32_t i = 0; i < n && 12 + 4 * (i + 1) <= fmt.length; i++) [attrs addObject:@(w[3 + i])];
            [l addObject:[NSString stringWithFormat:@"keyFormat tag %@ version %u count %u attributes %@",
                          [self fourCC:w[0]], w[1], n, [attrs componentsJoinedByString:@","]]];
        }
        [l addObject:[NSString stringWithFormat:@"catalogGlobalData %@", [self hex:[store catalogGlobalData] max:64]]];
        @try { [l addObject:[NSString stringWithFormat:@"renditionNamesWithKeys %@", [store renditionNamesWithKeys]]]; } @catch (id e) {}
        @try { [l addObject:[NSString stringWithFormat:@"allRenditionNames %@", [store allRenditionNames]]]; } @catch (id e) {}
        NSArray *keys = [store allAssetKeys];
        [l addObject:[NSString stringWithFormat:@"%lu keys", (unsigned long)keys.count]];
        for (id keyObject in keys) {
            NSData *key = [self keyData:keyObject attributes:attrs];
            NSMutableArray *vals = [NSMutableArray array];
            const uint16_t *k = key.bytes;
            for (NSUInteger i = 0; i < key.length / 2; i++) {
                NSString *a = i < attrs.count ? [attrs[i] stringValue] : @"?";
                if (k[i]) [vals addObject:[NSString stringWithFormat:@"%@=%u", a, k[i]]];
            }
            NSData *csi = [store assetForKey:key];
            ForkCSIHeader h;
            if ([self header:csi into:&h]) {
                char name[129]; memcpy(name, h.name, 128); name[128] = 0;
                [l addObject:[NSString stringWithFormat:@"- key [%@] csi %lu bytes tag %@ v%u flags 0x%x %ux%u scale %u fmt %@ colorspace 0x%x layout %u name '%s' info %u bitmaps %u",
                              [vals componentsJoinedByString:@" "], (unsigned long)csi.length, [self fourCC:h.tag], h.version, h.flags,
                              h.width, h.height, h.scale, [self fourCC:h.pixelFormat], h.colorSpace, h.layout, name, h.infoLength, h.bitmapCount]];
                [l addObject:[NSString stringWithFormat:@"  head %@", [self hex:csi max:224]]];
            } else {
                [l addObject:[NSString stringWithFormat:@"- key [%@] %lu bytes %@", [vals componentsJoinedByString:@" "],
                              (unsigned long)csi.length, [self hex:csi max:64]]];
            }
        }
    } @catch (NSException *e) {
        [l addObject:[NSString stringWithFormat:@"exception %@: %@", e.name, e.reason]];
    }
    return [l componentsJoinedByString:@"\n"];
}

+ (nullable NSData *)csiFor:(CGImageRef)icon like:(NSData *)templateCSI log:(NSMutableArray<NSString *> *)log {
    ForkCSIHeader h;
    if (![self header:templateCSI into:&h]) return nil;
    if (h.pixelFormat != kForkARGB || h.width == 0 || h.height == 0) return nil; // not a picture: kept as it is
    char cname[129]; memcpy(cname, h.name, 128); cname[128] = 0;
    NSString *name = [NSString stringWithUTF8String:cname] ?: @"";
    id wrapper = [[self make:@"CSIBitmapWrapper"] initWithPixelWidth:h.width pixelHeight:h.height];
    CGContextRef ctx = wrapper ? [wrapper bitmapContext] : NULL;
    if (!ctx) { [log addObject:[NSString stringWithFormat:@"no bitmap for %@", name]]; return nil; }
    CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
    // An app icon has no transparency (the App Store refuses one with alpha): drawn on white, marked opaque
    CGContextSetRGBFillColor(ctx, 1, 1, 1, 1);
    CGContextFillRect(ctx, CGRectMake(0, 0, h.width, h.height));
    CGContextDrawImage(ctx, CGRectMake(0, 0, h.width, h.height), icon);
    if ([wrapper respondsToSelector:@selector(setSourceAlphaInfo:)]) [wrapper setSourceAlphaInfo:kCGImageAlphaNoneSkipFirst];
    id gen = [[self make:@"CSIGenerator"] initWithCanvasSize:CGSizeMake(h.width, h.height) sliceCount:1 layout:(short)h.layout];
    if (!gen) { [log addObject:@"CSIGenerator missing"]; return nil; }
    [gen addBitmap:wrapper];
    [gen addSliceRect:CGRectMake(0, 0, h.width, h.height)];
    struct ForkMetrics m = { CGSizeZero, CGSizeZero, CGSizeMake(h.width, h.height) };
    [gen addMetrics:m];
    [gen setName:name];
    [gen setScaleFactor:MAX(1u, h.scale / 100u)];
    [gen setExifOrientation:1];
    ((void (*)(id, SEL, short))objc_msgSend)(gen, NSSelectorFromString(@"setColorSpaceID:"), (short)(h.colorSpace & 0xF)); /* CSIGenerator takes a short */
    [gen setOpacity:1.0];
    [gen setBlendMode:0];
    NSData *csi = [gen CSIRepresentationWithCompression:YES];
    [log addObject:[NSString stringWithFormat:@"drew %@ %ux%u @%ux: %lu bytes (template %lu)", name, h.width, h.height,
                    h.scale / 100u, (unsigned long)csi.length, (unsigned long)templateCSI.length]];
    return csi;
}

/// Opens the copy for writing; CUIMutableCommonAssetStorage's initWithPath: alone starts an empty catalog
+ (nullable id)openForWriting:(NSString *)path expecting:(NSUInteger)count log:(NSMutableArray<NSString *> *)log {
    id store = nil;
    @try { store = [[self make:@"CUIMutableCommonAssetStorage"] initWithPath:path forWriting:YES]; } @catch (id e) { store = nil; }
    NSUInteger n = store ? [[store allAssetKeys] count] : 0;
    [log addObject:[NSString stringWithFormat:@"open for writing: %@ (%lu of %lu renditions)", store ? @"yes" : @"no", (unsigned long)n, (unsigned long)count]];
    return (store && n == count) ? store : nil;
}

/// A new catalog with everything the template has (header, key format, names, appearances, renditions)
+ (nullable id)rebuild:(id)template at:(NSString *)path log:(NSMutableArray<NSString *> *)log {
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    id store = [[self make:@"CUIMutableCommonAssetStorage"] initWithPath:path];
    if (!store) return nil;
    [store setKeyFormatData:[template keyFormatData]];
    [store setStorageVersion:[template storageVersion]];
    [store setSchemaVersion:[template schemaVersion]];
    [store setKeySemantics:[template keySemantics]];
    ((void (*)(id, SEL, unsigned int))objc_msgSend)(store, NSSelectorFromString(@"setColorSpaceID:"), [template colorSpaceID]); /* the storage takes an unsigned int */
    @try { [store setDeploymentPlatform:[template deploymentPlatformString]]; } @catch (id e) {}
    @try { [store setDeploymentPlatformVersion:[template deploymentPlatformVersion]]; } @catch (id e) {}
    @try { [store setAuthoringTool:[template authoringTool]]; } @catch (id e) {}
    @try { const char *v = [template versionString]; if (v) [store setVersionString:v]; } @catch (id e) {}
    @try { [store setDistilledInCoreUIVersion:[template distilledInCoreUIVersion]]; } @catch (id e) {}
    @try {
        NSDictionary *appearances = [template appearances];
        for (NSString *name in appearances) [store setAppearanceIdentifier:[appearances[name] unsignedShortValue] forName:name];
    } @catch (id e) {}
    for (NSString *name in [template allRenditionNames]) {
        CGPoint hot = CGPointZero;
        const ForkKeyToken *k = [template renditionKeyForName:name.UTF8String hotSpot:&hot];
        if (k) [store setRenditionKey:k hotSpot:hot forName:name.UTF8String];
    }
    NSArray *attrs = [self attributesOf:template];
    NSUInteger n = 0;
    for (id keyObject in [template allAssetKeys]) {
        NSData *key = [self keyData:keyObject attributes:attrs];
        NSData *csi = [template assetForKey:key];
        if (csi && [store setAsset:csi forKey:key]) n++;
    }
    [store setRenditionCount:(unsigned int)n];
    [log addObject:[NSString stringWithFormat:@"rebuilt from the template: %lu renditions, names %@", (unsigned long)n,
                    [[template allRenditionNames] componentsJoinedByString:@","]]];
    return store;
}

+ (nullable NSString *)writeIcon:(CGImageRef)icon templatePath:(NSString *)templatePath toPath:(NSString *)outPath
                             log:(NSMutableArray<NSString *> *)log {
    if (![self loadCoreUI]) return @"CoreUI could not be loaded.";
    NSFileManager *fm = [NSFileManager defaultManager];
    @try {
        id template = [[self make:@"CUICommonAssetStorage"] initWithPath:templatePath];
        if (!template) return @"The template Assets.car could not be read.";
        NSArray *attrs = [self attributesOf:template];
        NSArray *templateKeys = [template allAssetKeys];
        [fm removeItemAtPath:outPath error:nil];
        NSError *err = nil;
        if (![fm copyItemAtPath:templatePath toPath:outPath error:&err]) return [NSString stringWithFormat:@"copy: %@", err.localizedDescription];
        id store = [self openForWriting:outPath expecting:templateKeys.count log:log];
        if (!store) store = [self rebuild:template at:outPath log:log];
        if (!store) return @"CUIMutableCommonAssetStorage could not make the catalog.";
        NSUInteger replaced = 0;
        for (id keyObject in templateKeys) {
            NSData *key = [self keyData:keyObject attributes:attrs];
            NSData *old = [template assetForKey:key];
            NSData *fresh = [self csiFor:icon like:old log:log];
            if (!fresh) continue;
            if (![store setAsset:fresh forKey:key]) return @"setAsset:forKey: refused a rendition.";
            replaced++;
        }
        if (replaced == 0) return @"The template has no picture to replace.";
        if (![store writeToDiskAndCompact:YES]) return @"writeToDiskAndCompact: failed.";
        [log addObject:[NSString stringWithFormat:@"wrote %@: %lu of %lu renditions drawn again", outPath.lastPathComponent,
                        (unsigned long)replaced, (unsigned long)templateKeys.count]];
    } @catch (NSException *e) {
        return [NSString stringWithFormat:@"%@: %@", e.name, e.reason];
    }
    return nil;
}

/// The color at a corner and at the center, to tell which picture came back
+ (NSString *)colorsOf:(CGImageRef)img {
    uint8_t px[16 * 16 * 4] = {0};
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(px, 16, 16, 8, 64, cs, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(cs);
    if (!c) return @"";
    CGContextDrawImage(c, CGRectMake(0, 0, 16, 16), img);
    CGContextRelease(c);
    const uint8_t *a = &px[(1 * 16 + 1) * 4], *m = &px[(8 * 16 + 8) * 4];
    return [NSString stringWithFormat:@"corner rgb(%u,%u,%u) center rgb(%u,%u,%u)", a[0], a[1], a[2], m[0], m[1], m[2]];
}

+ (NSString *)verifyCarAtPath:(NSString *)path imageName:(NSString *)name {
    if (![self loadCoreUI]) return @"CoreUI not found";
    NSMutableArray<NSString *> *l = [NSMutableArray array];
    @try {
        NSError *err = nil;
        id catalog = [[self make:@"CUICatalog"] initWithURL:[NSURL fileURLWithPath:path] error:&err];
        if (!catalog) return [NSString stringWithFormat:@"CUICatalog could not open it: %@", err.localizedDescription ?: @"?"];
        [l addObject:[NSString stringWithFormat:@"names %@", [[catalog allImageNames] componentsJoinedByString:@", "]]];
        for (id named in [catalog imagesWithName:name]) {
            if (![named respondsToSelector:@selector(image)]) { [l addObject:[NSString stringWithFormat:@"%@: %@", name, NSStringFromClass([named class])]]; continue; }
            CGImageRef img = [named image];
            double sc = ((double (*)(id, SEL))objc_msgSend)(named, NSSelectorFromString(@"scale"));
            [l addObject:[NSString stringWithFormat:@"%@ @%.0fx -> %zux%zu alpha %d %@", name, sc,
                          img ? CGImageGetWidth(img) : 0, img ? CGImageGetHeight(img) : 0,
                          img ? (int)CGImageGetAlphaInfo(img) : -1, img ? [self colorsOf:img] : @""]];
        }
        double sizes[] = { 60, 76, 1024 };
        for (int i = 0; i < 3; i++) {
            id named = [catalog iconImageWithName:name scaleFactor:(sizes[i] < 1000 ? 2 : 1) displayGamut:0 layoutDirection:0
                                      desiredSize:CGSizeMake(sizes[i], sizes[i])];
            CGImageRef img = [named respondsToSelector:@selector(image)] ? [named image] : NULL;
            [l addObject:[NSString stringWithFormat:@"iconImageWithName %@ %.0fpt: %@ %@", name, sizes[i],
                          img ? [NSString stringWithFormat:@"%zux%zu", CGImageGetWidth(img), CGImageGetHeight(img)] : @"none",
                          img ? [self colorsOf:img] : @""]];
        }
        for (int s = 1; s <= 3; s++) {
            id named = [catalog imageWithName:name scaleFactor:s];
            CGImageRef img = [named respondsToSelector:@selector(image)] ? [named image] : NULL;
            [l addObject:[NSString stringWithFormat:@"imageWithName %@ scale %d: %@", name, s,
                          img ? [NSString stringWithFormat:@"%zux%zu", CGImageGetWidth(img), CGImageGetHeight(img)] : @"none"]];
        }
    } @catch (NSException *e) {
        [l addObject:[NSString stringWithFormat:@"exception %@: %@", e.name, e.reason]];
    }
    return [l componentsJoinedByString:@"\n"];
}

@end
