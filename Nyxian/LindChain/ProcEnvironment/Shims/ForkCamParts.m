/*
 Fork doctoralvarez/Nyxian — version 1.0.1
 Changelog:
  - 1.0.1 (2026-12-20): AVFoundation gets the camera's real lock when it asks
    for it: an app that changed cameras closed.
  - 1.0.0 (2026-12-20): AVFoundation has no way to make an AVCapturePhoto or a
    code object, so these are subclasses that answer everything themselves.
    They skip init, and their dealloc skips AVFoundation's, whose private part
    was never set up.
*/

#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#import <ImageIO/ImageIO.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <string.h>
#import <LindChain/ProcEnvironment/Shims/ForkCamParts.h>
#import <LindChain/ProcEnvironment/Shims/ForkMicGuest.h>
#import <LindChain/ProcEnvironment/Shims/proxy.h>

#if !HOST_ENV

#pragma mark - Objects without AVFoundation's private part

static void ForkBareDealloc(void *object, SEL _cmd)
{
    /* frees the subclass's own variables and the memory, nothing of the superclass */
    static void *(*dispose)(void *) = NULL;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispose = (void *(*)(void *))dlsym(RTLD_DEFAULT, "object_dispose");
    });
    if(dispose != NULL)
    {
        dispose(object);
    }
}

static id ForkBareObject(Class cls)
{
    @synchronized(cls)
    {
        /* does nothing when it is already there */
        class_addMethod(cls, sel_registerName("dealloc"), (IMP)ForkBareDealloc, "v@:");
    }
    return class_createInstance(cls, 0);
}

#pragma mark - Photo

@interface ForkResolvedSettings : AVCaptureResolvedPhotoSettings {
@public
    int64_t identifier;
    CMVideoDimensions size;
    BOOL flash;
}
@end

@implementation ForkResolvedSettings

- (int64_t)uniqueID { return identifier; }
- (CMVideoDimensions)photoDimensions { return size; }
- (CMVideoDimensions)rawPhotoDimensions { return (CMVideoDimensions){ 0, 0 }; }
- (CMVideoDimensions)previewDimensions { return (CMVideoDimensions){ 0, 0 }; }
- (CMVideoDimensions)embeddedThumbnailDimensions { return (CMVideoDimensions){ 0, 0 }; }
- (CMVideoDimensions)rawEmbeddedThumbnailDimensions { return (CMVideoDimensions){ 0, 0 }; }
- (CMVideoDimensions)portraitEffectsMatteDimensions { return (CMVideoDimensions){ 0, 0 }; }
- (CMVideoDimensions)livePhotoMovieDimensions { return (CMVideoDimensions){ 0, 0 }; }
- (CMVideoDimensions)dimensionsForSemanticSegmentationMatteOfType:(NSString *)type { return (CMVideoDimensions){ 0, 0 }; }
- (BOOL)isFlashEnabled { return flash; }
- (BOOL)isRedEyeReductionEnabled { return NO; }
- (BOOL)isStillImageStabilizationEnabled { return NO; }
- (BOOL)isDualCameraFusionEnabled { return NO; }
- (BOOL)isVirtualDeviceFusionEnabled { return NO; }
- (NSUInteger)expectedPhotoCount { return 1; }
- (CMTimeRange)photoProcessingTimeRange { return CMTimeRangeMake(kCMTimeZero, CMTimeMake(1, 2)); }
- (NSString *)description { return [NSString stringWithFormat:@"<photo settings %lld>", (long long)identifier]; }
- (NSString *)debugDescription { return self.description; }

@end

AVCaptureResolvedPhotoSettings *ForkPhotoSettingsMake(AVCapturePhotoSettings *settings, CMVideoDimensions size)
{
    ForkResolvedSettings *resolved = ForkBareObject(ForkResolvedSettings.class);
    resolved->identifier = settings.uniqueID;
    resolved->size = size;
    resolved->flash = settings.flashMode == AVCaptureFlashModeOn;
    return resolved;
}

@interface ForkPhoto : AVCapturePhoto {
@public
    NSData *file;
    AVCaptureResolvedPhotoSettings *resolved;
    CMTime taken;
    id image;       /* CGImage */
    id pixels;      /* CVPixelBuffer */
    NSDictionary *properties;
}
@end

@implementation ForkPhoto

- (NSData *)fileDataRepresentation { return file; }
- (NSData *)fileDataRepresentationWithCustomizer:(id<AVCapturePhotoFileDataRepresentationCustomizer>)customizer { return file; }
- (AVCaptureResolvedPhotoSettings *)resolvedSettings { return resolved; }
- (CMTime)timestamp { return taken; }
- (NSInteger)photoCount { return 1; }
- (NSInteger)sequenceCount { return 0; }
- (BOOL)isRawPhoto { return NO; }
- (AVDepthData *)depthData { return nil; }
- (AVPortraitEffectsMatte *)portraitEffectsMatte { return nil; }
- (AVSemanticSegmentationMatte *)semanticSegmentationMatteForType:(NSString *)type { return nil; }
- (AVCameraCalibrationData *)cameraCalibrationData { return nil; }
- (AVCaptureBracketedStillImageSettings *)bracketSettings { return nil; }
- (NSDictionary *)embeddedThumbnailPhotoFormat { return nil; }
- (CVPixelBufferRef)previewPixelBuffer { return NULL; }
- (NSString *)description { return [NSString stringWithFormat:@"<photo, %lu bytes>", (unsigned long)file.length]; }
- (NSString *)debugDescription { return self.description; }

- (CGImageRef)CGImageRepresentation
{
    @synchronized(self)
    {
        if(image == nil && file != nil)
        {
            CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)file, NULL);
            if(source != NULL)
            {
                image = CFBridgingRelease(CGImageSourceCreateImageAtIndex(source, 0, NULL));
                CFRelease(source);
            }
        }
        return (__bridge CGImageRef)image;
    }
}

- (CGImageRef)previewCGImageRepresentation
{
    return [self CGImageRepresentation];
}

- (NSDictionary<NSString *, id> *)metadata
{
    @synchronized(self)
    {
        if(properties == nil && file != nil)
        {
            CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)file, NULL);
            if(source != NULL)
            {
                properties = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
                CFRelease(source);
            }
        }
        return properties ?: @{};
    }
}

- (CVPixelBufferRef)pixelBuffer
{
    CGImageRef picture = [self CGImageRepresentation];
    @synchronized(self)
    {
        if(pixels == nil && picture != NULL)
        {
            CVPixelBufferRef buffer = NULL;
            NSDictionary *attributes = @{ (NSString *)kCVPixelBufferIOSurfacePropertiesKey: @{} };
            if(CVPixelBufferCreate(kCFAllocatorDefault, CGImageGetWidth(picture), CGImageGetHeight(picture), kCVPixelFormatType_32BGRA, (__bridge CFDictionaryRef)attributes, &buffer) == kCVReturnSuccess && buffer != NULL)
            {
                [[CIContext context] render:[CIImage imageWithCGImage:picture] toCVPixelBuffer:buffer];
                pixels = CFBridgingRelease(buffer);
            }
        }
        return (__bridge CVPixelBufferRef)pixels;
    }
}

@end

AVCapturePhoto *ForkPhotoMake(NSData *data, AVCapturePhotoSettings *settings, CMTime time)
{
    CMVideoDimensions size = { 0, 0 };
    CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
    if(source != NULL)
    {
        NSDictionary *properties = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
        size.width = [properties[(NSString *)kCGImagePropertyPixelWidth] intValue];
        size.height = [properties[(NSString *)kCGImagePropertyPixelHeight] intValue];
        CFRelease(source);
    }
    ForkPhoto *photo = ForkBareObject(ForkPhoto.class);
    photo->file = data;
    photo->taken = time;
    photo->resolved = ForkPhotoSettingsMake(settings, size);
    return photo;
}

#pragma mark - Codes

@interface ForkCode : AVMetadataMachineReadableCodeObject {
@public
    NSString *kind;
    NSString *text;
    CGRect box;
    NSArray<NSDictionary *> *points;
    CMTime seen;
}
@end

@implementation ForkCode

- (AVMetadataObjectType)type { return kind; }
- (NSString *)stringValue { return text; }
- (CGRect)bounds { return box; }
- (NSArray<NSDictionary *> *)corners { return points; }
- (CMTime)time { return seen; }
- (CMTime)duration { return kCMTimeZero; }
- (CIBarcodeDescriptor *)descriptor { return nil; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@ \"%@\">", kind, text]; }
- (NSString *)debugDescription { return self.description; }

@end

NSArray<AVMetadataObject *> *ForkCodesMake(NSData *codes, NSArray<NSString *> *types, CGRect area, CMTime time)
{
    NSArray *list = codes != nil ? [NSPropertyListSerialization propertyListWithData:codes options:NSPropertyListImmutable format:NULL error:NULL] : nil;
    NSMutableArray<AVMetadataObject *> *objects = [NSMutableArray array];
    if(![list isKindOfClass:NSArray.class])
    {
        return objects;
    }
    for(NSDictionary *entry in list)
    {
        NSString *type = entry[@"type"];
        NSArray<NSNumber *> *box = entry[@"box"];
        if(type == nil || box.count != 4 || ![types containsObject:type])
        {
            continue;
        }
        CGRect bounds = CGRectMake(box[0].doubleValue, box[1].doubleValue, box[2].doubleValue, box[3].doubleValue);
        if(!CGRectIsEmpty(area) && !CGRectIntersectsRect(area, bounds))
        {
            continue;
        }
        ForkCode *code = ForkBareObject(ForkCode.class);
        code->kind = type;
        code->text = entry[@"text"];
        code->box = bounds;
        code->points = entry[@"corners"] ?: @[];
        code->seen = time;
        [objects addObject:code];
    }
    return objects;
}

AVMetadataObject *ForkCodeMoved(AVMetadataObject *object, CGPoint (^move)(CGPoint))
{
    if(![object isKindOfClass:ForkCode.class])
    {
        return nil;
    }
    ForkCode *from = (ForkCode *)object;
    ForkCode *code = ForkBareObject(ForkCode.class);
    code->kind = from->kind;
    code->text = from->text;
    code->seen = from->seen;
    CGPoint a = move(from->box.origin);
    CGPoint b = move(CGPointMake(CGRectGetMaxX(from->box), CGRectGetMaxY(from->box)));
    code->box = CGRectMake(MIN(a.x, b.x), MIN(a.y, b.y), fabs(a.x - b.x), fabs(a.y - b.y));
    NSMutableArray<NSDictionary *> *points = [NSMutableArray array];
    for(NSDictionary *corner in from->points)
    {
        CGPoint point = move(CGPointMake([corner[@"X"] doubleValue], [corner[@"Y"] doubleValue]));
        [points addObject:@{ @"X": @(point.x), @"Y": @(point.y) }];
    }
    code->points = points;
    return code;
}

#pragma mark - Zoom, focus, exposure and torch

/* camera's uniqueID -> control -> [value, x, y] */
static NSMutableDictionary<NSString *, NSMutableDictionary<NSString *, NSArray<NSNumber *> *> *> *gControls;

static NSArray<NSNumber *> *ForkControlGet(AVCaptureDevice *device, NSString *name)
{
    if(!ForkCamIsOn())
    {
        return nil;
    }
    @synchronized(gControls)
    {
        return gControls[device.uniqueID ?: @""][name];
    }
}

static void ForkControlSet(AVCaptureDevice *device, NSString *name, double value, CGPoint point)
{
    NSString *key = device.uniqueID ?: @"";
    @synchronized(gControls)
    {
        NSMutableDictionary *controls = gControls[key];
        if(controls == nil)
        {
            controls = [NSMutableDictionary dictionary];
            gControls[key] = controls;
        }
        controls[name] = @[ @(value), @(point.x), @(point.y) ];
    }
    [hostProcessProxy forkCamControl:name value:value x:point.x y:point.y];
}

static CGFloat (*orig_zoom)(AVCaptureDevice *, SEL);
static void (*orig_setZoom)(AVCaptureDevice *, SEL, CGFloat);
static void (*orig_rampZoom)(AVCaptureDevice *, SEL, CGFloat, float);
static BOOL (*orig_lock)(AVCaptureDevice *, SEL, NSError **);
static void (*orig_unlock)(AVCaptureDevice *, SEL);
static NSInteger (*orig_torchMode)(AVCaptureDevice *, SEL);
static void (*orig_setTorchMode)(AVCaptureDevice *, SEL, NSInteger);
static BOOL (*orig_setTorchLevel)(AVCaptureDevice *, SEL, float, NSError **);
static BOOL (*orig_torchActive)(AVCaptureDevice *, SEL);
static float (*orig_torchLevel)(AVCaptureDevice *, SEL);
static NSInteger (*orig_focusMode)(AVCaptureDevice *, SEL);
static void (*orig_setFocusMode)(AVCaptureDevice *, SEL, NSInteger);
static CGPoint (*orig_focusPoint)(AVCaptureDevice *, SEL);
static void (*orig_setFocusPoint)(AVCaptureDevice *, SEL, CGPoint);
static NSInteger (*orig_exposureMode)(AVCaptureDevice *, SEL);
static void (*orig_setExposureMode)(AVCaptureDevice *, SEL, NSInteger);
static CGPoint (*orig_exposurePoint)(AVCaptureDevice *, SEL);
static void (*orig_setExposurePoint)(AVCaptureDevice *, SEL, CGPoint);
static float (*orig_bias)(AVCaptureDevice *, SEL);
static void (*orig_setBias)(AVCaptureDevice *, SEL, float, void (^)(CMTime));

static CGFloat hook_zoom(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"zoom");
    return mine != nil ? mine[0].doubleValue : orig_zoom(self, _cmd);
}

static void hook_setZoom(AVCaptureDevice *self, SEL _cmd, CGFloat factor)
{
    if(!ForkCamIsOn())
    {
        orig_setZoom(self, _cmd, factor);
        return;
    }
    [self willChangeValueForKey:@"videoZoomFactor"];
    ForkControlSet(self, @"zoom", factor, CGPointZero);
    [self didChangeValueForKey:@"videoZoomFactor"];
}

static void hook_rampZoom(AVCaptureDevice *self, SEL _cmd, CGFloat factor, float rate)
{
    if(!ForkCamIsOn())
    {
        orig_rampZoom(self, _cmd, factor, rate);
        return;
    }
    [self willChangeValueForKey:@"videoZoomFactor"];
    ForkControlSet(self, @"zoom", factor, CGPointMake(rate, 0));
    [self didChangeValueForKey:@"videoZoomFactor"];
}

/* Nyxian has the camera now, so the lock may be refused in this process; the
   app is told YES all the same, what it sets goes to Nyxian. AVFoundation also
   locks the camera for itself (when the app changes cameras): it needs the real
   lock and the real answer, or it throws "without lockForConfiguration". */
static const char kForkLockKey;

static BOOL ForkCalledBySystem(void *address)
{
    Dl_info info;
    if(dladdr(address, &info) == 0 || info.dli_fname == NULL)
    {
        return NO;
    }
    return strncmp(info.dli_fname, "/System/", 8) == 0 || strncmp(info.dli_fname, "/usr/lib/", 9) == 0;
}

static BOOL hook_lock(AVCaptureDevice *self, SEL _cmd, NSError **error)
{
    void *caller = __builtin_return_address(0);
    if(!ForkCamIsOn() || ForkCalledBySystem(caller))
    {
        return orig_lock(self, _cmd, error);
    }
    BOOL real = orig_lock(self, _cmd, NULL);
    objc_setAssociatedObject(self, &kForkLockKey, @(real), OBJC_ASSOCIATION_RETAIN);
    return YES;
}

static void hook_unlock(AVCaptureDevice *self, SEL _cmd)
{
    void *caller = __builtin_return_address(0);
    NSNumber *mine = ForkCalledBySystem(caller) ? nil : objc_getAssociatedObject(self, &kForkLockKey);
    if(mine != nil)
    {
        objc_setAssociatedObject(self, &kForkLockKey, nil, OBJC_ASSOCIATION_RETAIN);
        if(!mine.boolValue)
        {
            return;
        }
    }
    orig_unlock(self, _cmd);
}

static void ForkTorch(AVCaptureDevice *device, float level)
{
    [device willChangeValueForKey:@"torchMode"];
    [device willChangeValueForKey:@"torchActive"];
    ForkControlSet(device, @"torch", level, CGPointZero);
    [device didChangeValueForKey:@"torchActive"];
    [device didChangeValueForKey:@"torchMode"];
}

static NSInteger hook_torchMode(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"torch");
    return mine != nil ? (mine[0].doubleValue > 0 ? AVCaptureTorchModeOn : AVCaptureTorchModeOff) : orig_torchMode(self, _cmd);
}

static void hook_setTorchMode(AVCaptureDevice *self, SEL _cmd, NSInteger mode)
{
    if(!ForkCamIsOn())
    {
        orig_setTorchMode(self, _cmd, mode);
        return;
    }
    ForkTorch(self, mode == AVCaptureTorchModeOn ? 1 : 0);
}

static BOOL hook_setTorchLevel(AVCaptureDevice *self, SEL _cmd, float level, NSError **error)
{
    if(!ForkCamIsOn())
    {
        return orig_setTorchLevel(self, _cmd, level, error);
    }
    /* AVCaptureMaxAvailableTorchLevel is above 1 */
    ForkTorch(self, level > 1 ? 1 : level);
    return YES;
}

static BOOL hook_torchActive(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"torch");
    return mine != nil ? mine[0].doubleValue > 0 : orig_torchActive(self, _cmd);
}

static float hook_torchLevel(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"torch");
    return mine != nil ? mine[0].floatValue : orig_torchLevel(self, _cmd);
}

static NSInteger hook_focusMode(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"focusMode");
    return mine != nil ? mine[0].integerValue : orig_focusMode(self, _cmd);
}

static void hook_setFocusMode(AVCaptureDevice *self, SEL _cmd, NSInteger mode)
{
    if(!ForkCamIsOn())
    {
        orig_setFocusMode(self, _cmd, mode);
        return;
    }
    ForkControlSet(self, @"focusMode", mode, CGPointZero);
}

static CGPoint hook_focusPoint(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"focusPoint");
    return mine != nil ? CGPointMake(mine[1].doubleValue, mine[2].doubleValue) : orig_focusPoint(self, _cmd);
}

static void hook_setFocusPoint(AVCaptureDevice *self, SEL _cmd, CGPoint point)
{
    if(!ForkCamIsOn())
    {
        orig_setFocusPoint(self, _cmd, point);
        return;
    }
    ForkControlSet(self, @"focusPoint", 0, point);
}

static NSInteger hook_exposureMode(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"exposureMode");
    return mine != nil ? mine[0].integerValue : orig_exposureMode(self, _cmd);
}

static void hook_setExposureMode(AVCaptureDevice *self, SEL _cmd, NSInteger mode)
{
    if(!ForkCamIsOn())
    {
        orig_setExposureMode(self, _cmd, mode);
        return;
    }
    ForkControlSet(self, @"exposureMode", mode, CGPointZero);
}

static CGPoint hook_exposurePoint(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"exposurePoint");
    return mine != nil ? CGPointMake(mine[1].doubleValue, mine[2].doubleValue) : orig_exposurePoint(self, _cmd);
}

static void hook_setExposurePoint(AVCaptureDevice *self, SEL _cmd, CGPoint point)
{
    if(!ForkCamIsOn())
    {
        orig_setExposurePoint(self, _cmd, point);
        return;
    }
    ForkControlSet(self, @"exposurePoint", 0, point);
}

static float hook_bias(AVCaptureDevice *self, SEL _cmd)
{
    NSArray<NSNumber *> *mine = ForkControlGet(self, @"bias");
    return mine != nil ? mine[0].floatValue : orig_bias(self, _cmd);
}

static void hook_setBias(AVCaptureDevice *self, SEL _cmd, float bias, void (^handler)(CMTime))
{
    if(!ForkCamIsOn())
    {
        orig_setBias(self, _cmd, bias, handler);
        return;
    }
    ForkControlSet(self, @"bias", bias, CGPointZero);
    if(handler != nil)
    {
        handler(CMClockGetTime(CMClockGetHostTimeClock()));
    }
}

/// Getter and setter together or neither
#define FORK_PAIR(cls, getter, getterName, setter, setterName) \
    (class_getInstanceMethod(cls, setter) != NULL \
     && ForkHook(cls, getter, (IMP)hook_##getterName, (IMP *)&orig_##getterName) \
     && ForkHook(cls, setter, (IMP)hook_##setterName, (IMP *)&orig_##setterName))

void ForkCamDeviceHook(AVCaptureDevice *device)
{
    if(device == nil)
    {
        return;
    }
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        gControls = [NSMutableDictionary dictionary];
        /* the cameras are a private subclass: the public class's methods are not the ones that run */
        Class cls = [device class];
        FORK_PAIR(cls, @selector(videoZoomFactor), zoom, @selector(setVideoZoomFactor:), setZoom);
        ForkHook(cls, @selector(rampToVideoZoomFactor:withRate:), (IMP)hook_rampZoom, (IMP *)&orig_rampZoom);
        ForkHook(cls, @selector(lockForConfiguration:), (IMP)hook_lock, (IMP *)&orig_lock);
        ForkHook(cls, @selector(unlockForConfiguration), (IMP)hook_unlock, (IMP *)&orig_unlock);
        FORK_PAIR(cls, @selector(torchMode), torchMode, @selector(setTorchMode:), setTorchMode);
        ForkHook(cls, @selector(isTorchActive), (IMP)hook_torchActive, (IMP *)&orig_torchActive);
        FORK_PAIR(cls, @selector(torchLevel), torchLevel, @selector(setTorchModeOnWithLevel:error:), setTorchLevel);
        FORK_PAIR(cls, @selector(focusMode), focusMode, @selector(setFocusMode:), setFocusMode);
        FORK_PAIR(cls, @selector(focusPointOfInterest), focusPoint, @selector(setFocusPointOfInterest:), setFocusPoint);
        FORK_PAIR(cls, @selector(exposureMode), exposureMode, @selector(setExposureMode:), setExposureMode);
        FORK_PAIR(cls, @selector(exposurePointOfInterest), exposurePoint, @selector(setExposurePointOfInterest:), setExposurePoint);
        FORK_PAIR(cls, @selector(exposureTargetBias), bias, @selector(setExposureTargetBias:completionHandler:), setBias);
    });
}

void ForkCamDeviceApply(AVCaptureDevice *device)
{
    if(device == nil || gControls == nil)
    {
        return;
    }
    NSDictionary<NSString *, NSArray<NSNumber *> *> *controls = nil;
    @synchronized(gControls)
    {
        controls = [gControls[device.uniqueID ?: @""] copy];
    }
    if(controls[@"zoom"] == nil && orig_zoom != NULL)
    {
        /* set before the session started, on iOS's own camera */
        CGFloat before = orig_zoom(device, @selector(videoZoomFactor));
        if(before > 1)
        {
            [hostProcessProxy forkCamControl:@"zoom" value:before x:0 y:0];
        }
    }
    /* the points before the modes: a mode is what makes the camera look at them */
    for(NSString *name in @[ @"zoom", @"focusPoint", @"focusMode", @"exposurePoint", @"exposureMode", @"bias", @"torch" ])
    {
        NSArray<NSNumber *> *control = controls[name];
        if(control != nil)
        {
            [hostProcessProxy forkCamControl:name value:control[0].doubleValue x:[name isEqualToString:@"zoom"] ? 0 : control[1].doubleValue y:control[2].doubleValue];
        }
    }
}

void ForkCamDeviceForget(void)
{
    if(gControls == nil)
    {
        return;
    }
    @synchronized(gControls)
    {
        [gControls removeAllObjects];
    }
}

#endif /* !HOST_ENV */
