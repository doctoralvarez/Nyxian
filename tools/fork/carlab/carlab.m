// carlab 1.0.0 (2026-12-28 19:50 America/Mazatlan): runs ForkCarWriter on macOS to compare with actool.
// usage: carlab report <car> | carlab write <icon.png> <template.car> <out.car> | carlab verify <car> <name>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import "ForkCarWriter.h"

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 3) { fprintf(stderr, "usage\n"); return 2; }
        NSString *cmd = @(argv[1]);
        if ([cmd isEqualToString:@"report"]) {
            printf("%s\n", [ForkCarWriter reportForCarAtPath:@(argv[2])].UTF8String);
            return 0;
        }
        if ([cmd isEqualToString:@"verify"] && argc >= 4) {
            printf("%s\n", [ForkCarWriter verifyCarAtPath:@(argv[2]) imageName:@(argv[3])].UTF8String);
            return 0;
        }
        if ([cmd isEqualToString:@"write"] && argc >= 5) {
            CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:@(argv[2])], NULL);
            CGImageRef img = src ? CGImageSourceCreateImageAtIndex(src, 0, NULL) : NULL;
            if (!img) { fprintf(stderr, "no image\n"); return 1; }
            NSMutableArray *log = [NSMutableArray array];
            NSString *err = [ForkCarWriter writeIcon:img templatePath:@(argv[3]) toPath:@(argv[4]) log:log];
            printf("%s\n", [log componentsJoinedByString:@"\n"].UTF8String);
            if (err) { fprintf(stderr, "ERROR: %s\n", err.UTF8String); return 1; }
            printf("OK\n");
            return 0;
        }
        if ([cmd isEqualToString:@"compile"] && argc >= 4) {
            CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:@(argv[2])], NULL);
            CGImageRef img = src ? CGImageSourceCreateImageAtIndex(src, 0, NULL) : NULL;
            if (!img) { fprintf(stderr, "no image\n"); return 1; }
            NSMutableArray *log = [NSMutableArray array];
            NSString *err = [ForkCarWriter compileAppIcon:img intoFolder:@(argv[3]) log:log];
            printf("%s\n", [log componentsJoinedByString:@"\n"].UTF8String);
            if (err) { fprintf(stderr, "ERROR: %s\n", err.UTF8String); return 1; }
            printf("OK\n");
            return 0;
        }
        fprintf(stderr, "bad command\n");
        return 2;
    }
}
