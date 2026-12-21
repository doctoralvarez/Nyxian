/*
 Fork doctoralvarez/Nyxian — version 1.1.1
 Changelog:
  - 1.1.1 (2026-12-20): a camera that iOS refuses to set up is an error for the
    app, it does not close Nyxian.
  - 1.1.0 (2026-12-20): the lens the app asks for, photos, codes, zoom, focus,
    exposure and torch.
  - 1.0.0 (2026-12-20): the camera for the apps that run inside Nyxian
    (see ForkCamHost.h). One app at a time: the last one that asks has it.
*/

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <QuartzCore/QuartzCore.h>
#import <LindChain/ProcEnvironment/Server/ForkCamHost.h>
#import <os/lock.h>

typedef void (^ForkCamReply)(IOSurface *surface, NSData *codes, int64_t value, int32_t timescale, BOOL running);

/* an app that stopped asking for this long (seconds) no longer holds the camera */
static const CFTimeInterval kForkCamIdle = 5.0;

@interface ForkCamClient ()

- (void)frame:(CMSampleBufferRef)sample;
- (void)codes:(NSData *)codes;
- (void)end;
/// Answers a question that waited too long; NO when the app is gone
- (BOOL)tick;

@end

/// Keeps itself until its photo is there
@interface ForkCamPhotographer : NSObject <AVCapturePhotoCaptureDelegate>

@property (nonatomic, copy) void (^reply)(NSData *data, NSString *error);
@property (nonatomic, strong) ForkCamPhotographer *keep;

@end

@interface ForkCamRecorder : NSObject <AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureMetadataOutputObjectsDelegate>

+ (instancetype)shared;
- (void)startClient:(ForkCamClient *)client position:(NSInteger)position lens:(NSString *)lens preset:(NSString *)preset format:(uint32_t)format angle:(double)angle codes:(NSString *)codes reply:(void (^)(NSString *error))reply;
- (void)client:(ForkCamClient *)client control:(NSString *)name value:(double)value point:(CGPoint)point;
- (void)client:(ForkCamClient *)client photoWithFlash:(NSInteger)flash jpeg:(BOOL)jpeg angle:(double)angle reply:(void (^)(NSData *data, NSString *error))reply;
- (void)stopClient:(ForkCamClient *)client;

@end

@implementation ForkCamPhotographer

- (void)captureOutput:(AVCapturePhotoOutput *)output didFinishProcessingPhoto:(AVCapturePhoto *)photo error:(NSError *)error
{
    NSData *data = error == nil ? [photo fileDataRepresentation] : nil;
    void (^reply)(NSData *, NSString *) = self.reply;
    self.reply = nil;
    if(reply != nil)
    {
        reply(data, data != nil ? nil : (error.localizedDescription ?: @"The photo is empty."));
    }
}

- (void)captureOutput:(AVCapturePhotoOutput *)output didFinishCaptureForResolvedSettings:(AVCaptureResolvedPhotoSettings *)resolvedSettings error:(NSError *)error
{
    void (^reply)(NSData *, NSString *) = self.reply;
    self.reply = nil;
    if(reply != nil)
    {
        reply(nil, error.localizedDescription ?: @"There was no photo.");
    }
    self.keep = nil;
}

@end

@implementation ForkCamRecorder {
    dispatch_queue_t _queue;
    dispatch_queue_t _frames;
    dispatch_source_t _watch;
    AVCaptureSession *_session;
    AVCaptureDevice *_device;
    AVCapturePhotoOutput *_photos;
    os_unfair_lock _lock;
    __weak ForkCamClient *_client; /* under _lock */
}

+ (instancetype)shared
{
    static ForkCamRecorder *shared = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        shared = [[ForkCamRecorder alloc] init];
    });
    return shared;
}

- (instancetype)init
{
    self = [super init];
    if(self)
    {
        _lock = OS_UNFAIR_LOCK_INIT;
        _queue = dispatch_queue_create("com.doctoralvarez.nyxian.camera", DISPATCH_QUEUE_SERIAL);
        _frames = dispatch_queue_create("com.doctoralvarez.nyxian.camera-frames", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (ForkCamClient *)client
{
    os_unfair_lock_lock(&_lock);
    ForkCamClient *client = _client;
    os_unfair_lock_unlock(&_lock);
    return client;
}

- (void)setClient:(ForkCamClient *)client
{
    os_unfair_lock_lock(&_lock);
    _client = client;
    os_unfair_lock_unlock(&_lock);
}

- (void)startClient:(ForkCamClient *)client position:(NSInteger)position lens:(NSString *)lens preset:(NSString *)preset format:(uint32_t)format angle:(double)angle codes:(NSString *)codes reply:(void (^)(NSString *))reply
{
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
        dispatch_async(self->_queue, ^{
            if(!granted)
            {
                reply(@"Nyxian has no camera permission (Settings > Privacy & Security > Camera).");
                return;
            }
            ForkCamClient *previous = [self client];
            if(previous != nil && previous != client)
            {
                [previous end];
            }
            [self stopSession];
            [self setClient:client];
            NSString *error = nil;
            @try
            {
                error = [self startSessionAt:position lens:lens preset:preset format:format angle:angle codes:codes];
            }
            @catch(NSException *exception)
            {
                error = [NSString stringWithFormat:@"Nyxian: camera: %@", exception.reason];
            }
            if(error != nil)
            {
                NSLog(@"ForkCam: %@", error);
                [self stopSession];
                [self setClient:nil];
            }
            else
            {
                [self watch];
            }
            reply(error);
        });
    }];
}

- (void)stopClient:(ForkCamClient *)client
{
    dispatch_async(_queue, ^{
        if([self client] == client)
        {
            [self setClient:nil];
            [self stopSession];
        }
    });
}

#pragma mark - Camera (on _queue)

- (NSString *)startSessionAt:(NSInteger)position lens:(NSString *)lens preset:(NSString *)preset format:(uint32_t)format angle:(double)angle codes:(NSString *)codes
{
    AVCaptureDevicePosition side = position == AVCaptureDevicePositionFront ? AVCaptureDevicePositionFront : AVCaptureDevicePositionBack;
    AVCaptureDevice *device = lens.length > 0 ? [AVCaptureDevice defaultDeviceWithDeviceType:lens mediaType:AVMediaTypeVideo position:side] : nil;
    if(device == nil)
    {
        device = [AVCaptureDevice defaultDeviceWithDeviceType:AVCaptureDeviceTypeBuiltInWideAngleCamera mediaType:AVMediaTypeVideo position:side];
    }
    if(device == nil)
    {
        device = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    }
    if(device == nil)
    {
        return @"Nyxian: no camera available.";
    }
    NSError *error = nil;
    AVCaptureDeviceInput *input = [AVCaptureDeviceInput deviceInputWithDevice:device error:&error];
    if(input == nil)
    {
        return [NSString stringWithFormat:@"Nyxian: camera: %@", error.localizedDescription];
    }
    
    AVCaptureSession *session = [[AVCaptureSession alloc] init];
    /* the sound comes from ForkMicHost, which has its own audio session set up */
    session.automaticallyConfiguresApplicationAudioSession = NO;
    [session beginConfiguration];
    if(![session canAddInput:input])
    {
        [session commitConfiguration];
        return @"Nyxian: the camera cannot be used now.";
    }
    [session addInput:input];
    
    AVCaptureVideoDataOutput *output = [[AVCaptureVideoDataOutput alloc] init];
    output.alwaysDiscardsLateVideoFrames = YES;
    if(![session canAddOutput:output])
    {
        [session commitConfiguration];
        return @"Nyxian: the camera gives no frames.";
    }
    [session addOutput:output];
    
    if(preset.length > 0 && ![preset isEqualToString:AVCaptureSessionPresetInputPriority] && [session canSetSessionPreset:preset])
    {
        session.sessionPreset = preset;
    }
    else if([session canSetSessionPreset:AVCaptureSessionPreset1920x1080])
    {
        session.sessionPreset = AVCaptureSessionPreset1920x1080;
    }
    
    AVCapturePhotoOutput *photos = [[AVCapturePhotoOutput alloc] init];
    if([session canAddOutput:photos])
    {
        [session addOutput:photos];
        _photos = photos;
    }
    
    if(codes.length > 0)
    {
        AVCaptureMetadataOutput *reader = [[AVCaptureMetadataOutput alloc] init];
        if([session canAddOutput:reader])
        {
            [session addOutput:reader];
            NSMutableArray<AVMetadataObjectType> *types = [NSMutableArray array];
            for(NSString *type in [codes componentsSeparatedByString:@","])
            {
                if([reader.availableMetadataObjectTypes containsObject:type])
                {
                    [types addObject:type];
                }
            }
            reader.metadataObjectTypes = types;
            [reader setMetadataObjectsDelegate:self queue:_frames];
        }
    }
    
    NSNumber *wanted = @(format);
    if(![output.availableVideoCVPixelFormatTypes containsObject:wanted])
    {
        wanted = @(kCVPixelFormatType_32BGRA);
    }
    output.videoSettings = @{ (NSString *)kCVPixelBufferPixelFormatTypeKey: wanted };
    [output setSampleBufferDelegate:self queue:_frames];
    
    AVCaptureConnection *connection = [output connectionWithMediaType:AVMediaTypeVideo];
    if([connection isVideoRotationAngleSupported:angle])
    {
        connection.videoRotationAngle = angle;
    }
    if(connection.isVideoMirroringSupported)
    {
        connection.automaticallyAdjustsVideoMirroring = NO;
        connection.videoMirrored = NO;
    }
    [session commitConfiguration];
    
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(sessionEnded:) name:AVCaptureSessionRuntimeErrorNotification object:session];
    
    _session = session;
    _device = device;
    [session startRunning];
    if(!session.isRunning)
    {
        return @"Nyxian: the camera did not start.";
    }
    NSLog(@"ForkCam: capturing for an app");
    return nil;
}

- (void)stopSession
{
    if(_session == nil)
    {
        return;
    }
    [NSNotificationCenter.defaultCenter removeObserver:self name:AVCaptureSessionRuntimeErrorNotification object:_session];
    [_session stopRunning];
    _session = nil;
    _device = nil;
    _photos = nil;
}

#pragma mark Controls and photos

- (void)client:(ForkCamClient *)client control:(NSString *)name value:(double)value point:(CGPoint)point
{
    dispatch_async(_queue, ^{
        AVCaptureDevice *device = self->_device;
        NSError *error = nil;
        if(device == nil || [self client] != client || ![device lockForConfiguration:&error])
        {
            return;
        }
        @try
        {
            [self apply:name value:value point:point to:device];
        }
        @catch(NSException *exception)
        {
            NSLog(@"ForkCam: %@: %@", name, exception.reason);
        }
        [device unlockForConfiguration];
    });
}

- (void)apply:(NSString *)name value:(double)value point:(CGPoint)point to:(AVCaptureDevice *)device
{
    if([name isEqualToString:@"zoom"])
    {
        CGFloat factor = MAX(device.minAvailableVideoZoomFactor, MIN(value, device.maxAvailableVideoZoomFactor));
        if(point.x > 0)
        {
            /* x: how fast, for a ramp */
            [device rampToVideoZoomFactor:factor withRate:(float)point.x];
        }
        else
        {
            device.videoZoomFactor = factor;
        }
    }
    else if([name isEqualToString:@"torch"])
    {
        if(!device.hasTorch)
        {
            return;
        }
        if(value > 0)
        {
            [device setTorchModeOnWithLevel:(float)MIN(value, 1.0) error:nil];
        }
        else
        {
            device.torchMode = AVCaptureTorchModeOff;
        }
    }
    else if([name isEqualToString:@"focusPoint"])
    {
        if(device.isFocusPointOfInterestSupported)
        {
            device.focusPointOfInterest = point;
        }
    }
    else if([name isEqualToString:@"focusMode"])
    {
        AVCaptureFocusMode mode = (AVCaptureFocusMode)(NSInteger)value;
        if([device isFocusModeSupported:mode])
        {
            device.focusMode = mode;
        }
    }
    else if([name isEqualToString:@"exposurePoint"])
    {
        if(device.isExposurePointOfInterestSupported)
        {
            device.exposurePointOfInterest = point;
        }
    }
    else if([name isEqualToString:@"exposureMode"])
    {
        AVCaptureExposureMode mode = (AVCaptureExposureMode)(NSInteger)value;
        if([device isExposureModeSupported:mode])
        {
            device.exposureMode = mode;
        }
    }
    else if([name isEqualToString:@"bias"])
    {
        float bias = MAX(device.minExposureTargetBias, MIN((float)value, device.maxExposureTargetBias));
        [device setExposureTargetBias:bias completionHandler:nil];
    }
}

- (void)client:(ForkCamClient *)client photoWithFlash:(NSInteger)flash jpeg:(BOOL)jpeg angle:(double)angle reply:(void (^)(NSData *, NSString *))reply
{
    dispatch_async(_queue, ^{
        AVCapturePhotoOutput *photos = self->_photos;
        AVCaptureConnection *connection = [photos connectionWithMediaType:AVMediaTypeVideo];
        if([self client] != client || photos == nil || !connection.isActive)
        {
            reply(nil, @"Nyxian: the camera cannot take photos now.");
            return;
        }
        @try
        {
            if([connection isVideoRotationAngleSupported:angle])
            {
                connection.videoRotationAngle = angle;
            }
            BOOL hevc = !jpeg && [photos.availablePhotoCodecTypes containsObject:AVVideoCodecTypeHEVC];
            AVCapturePhotoSettings *settings = [AVCapturePhotoSettings photoSettingsWithFormat:@{ AVVideoCodecKey: hevc ? AVVideoCodecTypeHEVC : AVVideoCodecTypeJPEG }];
            if([photos.supportedFlashModes containsObject:@(flash)])
            {
                settings.flashMode = (AVCaptureFlashMode)flash;
            }
            ForkCamPhotographer *photographer = [[ForkCamPhotographer alloc] init];
            photographer.reply = reply;
            photographer.keep = photographer;
            [photos capturePhotoWithSettings:settings delegate:photographer];
        }
        @catch(NSException *exception)
        {
            reply(nil, exception.reason ?: @"Nyxian: the photo failed.");
        }
    });
}

- (void)captureOutput:(AVCaptureOutput *)output didOutputMetadataObjects:(NSArray<__kindof AVMetadataObject *> *)metadataObjects fromConnection:(AVCaptureConnection *)connection
{
    NSMutableArray<NSDictionary *> *list = [NSMutableArray array];
    for(AVMetadataObject *object in metadataObjects)
    {
        if(![object isKindOfClass:AVMetadataMachineReadableCodeObject.class])
        {
            continue;
        }
        AVMetadataMachineReadableCodeObject *code = (AVMetadataMachineReadableCodeObject *)object;
        CGRect box = code.bounds;
        NSMutableDictionary *entry = [NSMutableDictionary dictionary];
        entry[@"type"] = code.type;
        entry[@"box"] = @[ @(box.origin.x), @(box.origin.y), @(box.size.width), @(box.size.height) ];
        entry[@"corners"] = code.corners;
        entry[@"text"] = code.stringValue;
        [list addObject:entry];
    }
    /* an empty list too: the app hears that the code left the picture */
    [[self client] codes:[NSPropertyListSerialization dataWithPropertyList:list format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil]];
}

- (void)sessionEnded:(NSNotification *)notification
{
    id session = notification.object;
    dispatch_async(_queue, ^{
        if(session != self->_session)
        {
            return;
        }
        [[self client] end];
        [self setClient:nil];
        [self stopSession];
    });
}

- (void)watch
{
    if(_watch != nil)
    {
        return;
    }
    _watch = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, _queue);
    dispatch_source_set_timer(_watch, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2), NSEC_PER_SEC / 2, NSEC_PER_SEC / 10);
    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(_watch, ^{
        [weakSelf check];
    });
    dispatch_resume(_watch);
}

- (void)check
{
    ForkCamClient *client = [self client];
    if(client != nil && [client tick])
    {
        return;
    }
    [client end];
    [self setClient:nil];
    [self stopSession];
    if(_watch != nil)
    {
        dispatch_source_cancel(_watch);
        _watch = nil;
    }
}

- (void)captureOutput:(AVCaptureOutput *)output didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer fromConnection:(AVCaptureConnection *)connection
{
    [[self client] frame:sampleBuffer];
}

@end

@implementation ForkCamClient {
    os_unfair_lock _lock;
    BOOL _running;
    ForkCamReply _waiting;
    CFTimeInterval _asked;
    NSMutableArray *_kept;  /* the last frames, so the camera does not write over one the app is using */
    BOOL _fresh;            /* the last of _kept was not handed out yet */
    NSData *_codes;         /* read since the last frame handed out */
}

- (instancetype)init
{
    self = [super init];
    if(self)
    {
        _lock = OS_UNFAIR_LOCK_INIT;
        _kept = [NSMutableArray array];
    }
    return self;
}

- (void)startWithPosition:(NSInteger)position lens:(NSString *)lens preset:(NSString *)preset format:(uint32_t)format angle:(double)angle codes:(NSString *)codes reply:(void (^)(NSString *))reply
{
    os_unfair_lock_lock(&_lock);
    _running = YES;
    _fresh = NO;
    _asked = CACurrentMediaTime();
    os_unfair_lock_unlock(&_lock);
    [ForkCamRecorder.shared startClient:self position:position lens:lens preset:preset format:format angle:angle codes:codes reply:^(NSString *error) {
        if(error != nil)
        {
            [self end];
        }
        else
        {
            os_unfair_lock_lock(&self->_lock);
            self->_asked = CACurrentMediaTime();
            os_unfair_lock_unlock(&self->_lock);
        }
        reply(error);
    }];
}

static void ForkCamSend(ForkCamReply reply, CMSampleBufferRef sample, NSData *codes)
{
    CVImageBufferRef image = CMSampleBufferGetImageBuffer(sample);
    IOSurfaceRef surface = image != NULL ? CVPixelBufferGetIOSurface(image) : NULL;
    CMTime time = CMSampleBufferGetPresentationTimeStamp(sample);
    reply((__bridge IOSurface *)surface, codes, time.value, time.timescale, YES);
}

- (void)control:(NSString *)name value:(double)value point:(CGPoint)point
{
    [ForkCamRecorder.shared client:self control:name value:value point:point];
}

- (void)photoWithFlash:(NSInteger)flash jpeg:(BOOL)jpeg angle:(double)angle reply:(void (^)(NSData *, NSString *))reply
{
    [ForkCamRecorder.shared client:self photoWithFlash:flash jpeg:jpeg angle:angle reply:reply];
}

- (void)codes:(NSData *)codes
{
    os_unfair_lock_lock(&_lock);
    if(_running)
    {
        _codes = codes;
    }
    os_unfair_lock_unlock(&_lock);
}

- (void)readWithReply:(void (^)(IOSurface *, NSData *, int64_t, int32_t, BOOL))reply
{
    ForkCamReply older = nil;
    id sample = nil;
    NSData *codes = nil;
    os_unfair_lock_lock(&_lock);
    BOOL running = _running;
    _asked = CACurrentMediaTime();
    older = _waiting;
    _waiting = nil;
    if(running)
    {
        if(_fresh)
        {
            sample = _kept.lastObject;
            _fresh = NO;
            codes = _codes;
            _codes = nil;
        }
        else
        {
            _waiting = [reply copy];
        }
    }
    os_unfair_lock_unlock(&_lock);
    
    if(older != nil)
    {
        older(nil, nil, 0, 1, running);
    }
    if(!running)
    {
        reply(nil, nil, 0, 1, NO);
    }
    else if(sample != nil)
    {
        ForkCamSend(reply, (__bridge CMSampleBufferRef)sample, codes);
    }
}

- (void)frame:(CMSampleBufferRef)sample
{
    ForkCamReply waiting = nil;
    NSData *codes = nil;
    os_unfair_lock_lock(&_lock);
    if(_running)
    {
        [_kept addObject:(__bridge id)sample];
        if(_kept.count > 3)
        {
            [_kept removeObjectAtIndex:0];
        }
        waiting = _waiting;
        _waiting = nil;
        _fresh = waiting == nil;
        if(waiting != nil)
        {
            codes = _codes;
            _codes = nil;
        }
    }
    os_unfair_lock_unlock(&_lock);
    if(waiting != nil)
    {
        ForkCamSend(waiting, sample, codes);
    }
}

- (BOOL)tick
{
    ForkCamReply waiting = nil;
    os_unfair_lock_lock(&_lock);
    CFTimeInterval quiet = CACurrentMediaTime() - _asked;
    BOOL alive = _running && quiet < kForkCamIdle;
    if(alive && quiet > 1.0)
    {
        waiting = _waiting;
        _waiting = nil;
    }
    os_unfair_lock_unlock(&_lock);
    if(waiting != nil)
    {
        waiting(nil, nil, 0, 1, YES);
    }
    return alive;
}

- (void)stop
{
    [self end];
    [ForkCamRecorder.shared stopClient:self];
}

- (void)end
{
    os_unfair_lock_lock(&_lock);
    ForkCamReply waiting = _waiting;
    _waiting = nil;
    _running = NO;
    _fresh = NO;
    _codes = nil;
    [_kept removeAllObjects];
    os_unfair_lock_unlock(&_lock);
    if(waiting != nil)
    {
        waiting(nil, nil, 0, 1, NO);
    }
}

@end
