/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-12-20): the camera for the apps that run inside Nyxian
    (see ForkCamHost.h). One app at a time: the last one that asks has it.
*/

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <QuartzCore/QuartzCore.h>
#import <LindChain/ProcEnvironment/Server/ForkCamHost.h>
#import <os/lock.h>

typedef void (^ForkCamReply)(IOSurface *surface, int64_t value, int32_t timescale, BOOL running);

/* an app that stopped asking for this long (seconds) no longer holds the camera */
static const CFTimeInterval kForkCamIdle = 5.0;

@interface ForkCamClient ()

- (void)frame:(CMSampleBufferRef)sample;
- (void)end;
/// Answers a question that waited too long; NO when the app is gone
- (BOOL)tick;

@end

@interface ForkCamRecorder : NSObject <AVCaptureVideoDataOutputSampleBufferDelegate>

+ (instancetype)shared;
- (void)startClient:(ForkCamClient *)client position:(NSInteger)position preset:(NSString *)preset format:(uint32_t)format angle:(double)angle reply:(void (^)(NSString *error))reply;
- (void)stopClient:(ForkCamClient *)client;

@end

@implementation ForkCamRecorder {
    dispatch_queue_t _queue;
    dispatch_queue_t _frames;
    dispatch_source_t _watch;
    AVCaptureSession *_session;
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

- (void)startClient:(ForkCamClient *)client position:(NSInteger)position preset:(NSString *)preset format:(uint32_t)format angle:(double)angle reply:(void (^)(NSString *))reply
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
            NSString *error = [self startSessionAt:position preset:preset format:format angle:angle];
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

- (NSString *)startSessionAt:(NSInteger)position preset:(NSString *)preset format:(uint32_t)format angle:(double)angle
{
    AVCaptureDevicePosition side = position == AVCaptureDevicePositionFront ? AVCaptureDevicePositionFront : AVCaptureDevicePositionBack;
    AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithDeviceType:AVCaptureDeviceTypeBuiltInWideAngleCamera mediaType:AVMediaTypeVideo position:side];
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
    
    if(preset.length > 0 && ![preset isEqualToString:AVCaptureSessionPresetInputPriority] && ![preset isEqualToString:AVCaptureSessionPresetPhoto] && [session canSetSessionPreset:preset])
    {
        session.sessionPreset = preset;
    }
    else if([session canSetSessionPreset:AVCaptureSessionPreset1920x1080])
    {
        session.sessionPreset = AVCaptureSessionPreset1920x1080;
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

- (void)startWithPosition:(NSInteger)position preset:(NSString *)preset format:(uint32_t)format angle:(double)angle reply:(void (^)(NSString *))reply
{
    os_unfair_lock_lock(&_lock);
    _running = YES;
    _fresh = NO;
    _asked = CACurrentMediaTime();
    os_unfair_lock_unlock(&_lock);
    [ForkCamRecorder.shared startClient:self position:position preset:preset format:format angle:angle reply:^(NSString *error) {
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

static void ForkCamSend(ForkCamReply reply, CMSampleBufferRef sample)
{
    CVImageBufferRef image = CMSampleBufferGetImageBuffer(sample);
    IOSurfaceRef surface = image != NULL ? CVPixelBufferGetIOSurface(image) : NULL;
    CMTime time = CMSampleBufferGetPresentationTimeStamp(sample);
    reply((__bridge IOSurface *)surface, time.value, time.timescale, YES);
}

- (void)readWithReply:(void (^)(IOSurface *, int64_t, int32_t, BOOL))reply
{
    ForkCamReply older = nil;
    id sample = nil;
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
        }
        else
        {
            _waiting = [reply copy];
        }
    }
    os_unfair_lock_unlock(&_lock);
    
    if(older != nil)
    {
        older(nil, 0, 1, running);
    }
    if(!running)
    {
        reply(nil, 0, 1, NO);
    }
    else if(sample != nil)
    {
        ForkCamSend(reply, (__bridge CMSampleBufferRef)sample);
    }
}

- (void)frame:(CMSampleBufferRef)sample
{
    ForkCamReply waiting = nil;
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
    }
    os_unfair_lock_unlock(&_lock);
    if(waiting != nil)
    {
        ForkCamSend(waiting, sample);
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
        waiting(nil, 0, 1, YES);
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
    [_kept removeAllObjects];
    os_unfair_lock_unlock(&_lock);
    if(waiting != nil)
    {
        waiting(nil, 0, 1, NO);
    }
}

@end
