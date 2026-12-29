/*
 Fork doctoralvarez/Nyxian — ForkCarWriter version 1.0.0
 Changelog:
  - 1.0.0 (2026-12-28 19:45 America/Mazatlan): compiles an app icon into Assets.car on the device with CoreUI's own
    writer (CSIGenerator, CSIBitmapWrapper, CUIMutableCommonAssetStorage), no Mac and no actool. A template
    Assets.car made once by actool gives the keys, names and sizes; every picture in it is drawn again from the
    new icon and stored under the same key. Also a report of a .car (keys, renditions) and a check that reads the
    result back with CUICatalog. The same file builds on macOS for testing (tools/fork/carlab). Needs proper testing.
*/

#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

@interface ForkCarWriter : NSObject

/// Text report of a compiled asset catalog: header, key format, every key with its rendition
+ (NSString *)reportForCarAtPath:(NSString *)path;

/// Copies templatePath to outPath and replaces every bitmap rendition with `icon` drawn at that rendition's size.
/// Returns nil when it worked, otherwise what went wrong. `log` gets one line per step.
+ (nullable NSString *)writeIcon:(CGImageRef)icon
                    templatePath:(NSString *)templatePath
                          toPath:(NSString *)outPath
                             log:(NSMutableArray<NSString *> *)log;

/// Compiles the app icon into folder (Config/AssetCatalog): Assets.car from the built-in actool template,
/// AppIcon60x60@2x.png, AppIcon76x76@2x~ipad.png and partial.plist, as the Mac's actool leaves them.
/// Returns nil when it worked, otherwise what went wrong.
+ (nullable NSString *)compileAppIcon:(CGImageRef)icon intoFolder:(NSString *)folder log:(NSMutableArray<NSString *> *)log;

/// Opens the .car with CUICatalog (the reader apps use) and reads the named image at each scale. Text report.
+ (NSString *)verifyCarAtPath:(NSString *)path imageName:(NSString *)name;

@end

NS_ASSUME_NONNULL_END
