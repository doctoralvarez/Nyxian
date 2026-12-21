/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-12-20): photos (AVCapturePhotoOutput), codes
    (AVCaptureMetadataOutput), the lens the app picks, zoom, focus, exposure
    and torch (ForkCamParts), and the preview layer's point conversions.
  - 1.0.0 (2026-12-20): a session without a microphone runs as iOS runs it, and
    moves to Nyxian's camera only if iOS stops it. A session with a microphone
    goes to Nyxian at once (iOS never lets this process record sound).
    Covered: AVCaptureVideoPreviewLayer, AVCaptureVideoDataOutput,
    AVCaptureAudioDataOutput and AVCaptureMovieFileOutput. Not covered: several
    cameras at once, faces, Live Photos, RAW, depth, and frame rates or formats
    set on the device.
*/

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <IOSurface/IOSurfaceObjC.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <stdatomic.h>
#import <stdbool.h>
#import <LindChain/ProcEnvironment/Shims/ForkCamGuest.h>
#import <LindChain/ProcEnvironment/Shims/ForkCamParts.h>
#import <LindChain/ProcEnvironment/Shims/ForkMicGuest.h>
#import <LindChain/ProcEnvironment/Shims/proxy.h>

#if !HOST_ENV

static const char kForkSessionKey;
static const char kForkPreviewKey;
static const char kForkCamQueueKey;

static dispatch_queue_t ForkCamQueue(void)
{
    static dispatch_queue_t queue = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("com.doctoralvarez.nyxian.guest-camera", DISPATCH_QUEUE_SERIAL);
        dispatch_queue_set_specific(queue, &kForkCamQueueKey, (void *)&kForkCamQueueKey, NULL);
    });
    return queue;
}

static void ForkCamSync(dispatch_block_t work)
{
    if(dispatch_get_specific(&kForkCamQueueKey) != NULL)
    {
        work();
    }
    else
    {
        dispatch_sync(ForkCamQueue(), work);
    }
}

#pragma mark - Movie file

/// What AVCaptureMovieFileOutput does, with Nyxian's picture and sound. On ForkCamQueue.
@interface ForkMovie : NSObject {
@public
    AVCaptureMovieFileOutput *output;
    NSURL *url;
    id<AVCaptureFileOutputRecordingDelegate> delegate;
    BOOL wantsSound;
    double angle;       /* clockwise, on top of the frames' own */
    CMTime first;
    CMTime last;
}
- (void)video:(CMSampleBufferRef)sample;
- (void)audio:(CMSampleBufferRef)sample;
- (void)finish;
@end

@implementation ForkMovie {
    AVAssetWriter *_writer;
    AVAssetWriterInput *_video;
    AVAssetWriterInput *_audio;
    NSError *_problem;
}

- (void)begin:(CMSampleBufferRef)sample
{
    CMVideoDimensions size = CMVideoFormatDescriptionGetDimensions(CMSampleBufferGetFormatDescription(sample));
    NSError *error = nil;
    AVAssetWriter *writer = [[AVAssetWriter alloc] initWithURL:url fileType:AVFileTypeQuickTimeMovie error:&error];
    if(writer == nil)
    {
        _problem = error;
        return;
    }
    NSDictionary *videoSettings = @{
        AVVideoCodecKey: AVVideoCodecTypeH264,
        AVVideoWidthKey: @(size.width),
        AVVideoHeightKey: @(size.height),
    };
    _video = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:videoSettings];
    _video.expectsMediaDataInRealTime = YES;
    _video.transform = CGAffineTransformMakeRotation(angle * M_PI / 180.0);
    if([writer canAddInput:_video])
    {
        [writer addInput:_video];
    }
    if(wantsSound)
    {
        NSDictionary *audioSettings = @{
            AVFormatIDKey: @(kAudioFormatMPEG4AAC),
            AVSampleRateKey: @48000,
            AVNumberOfChannelsKey: @1,
            AVEncoderBitRateKey: @96000,
        };
        _audio = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeAudio outputSettings:audioSettings];
        _audio.expectsMediaDataInRealTime = YES;
        if([writer canAddInput:_audio])
        {
            [writer addInput:_audio];
        }
        else
        {
            _audio = nil;
        }
    }
    if(![writer startWriting])
    {
        _problem = writer.error;
        return;
    }
    first = CMSampleBufferGetPresentationTimeStamp(sample);
    last = first;
    [writer startSessionAtSourceTime:first];
    _writer = writer;
    
    id<AVCaptureFileOutputRecordingDelegate> listener = delegate;
    AVCaptureMovieFileOutput *owner = output;
    NSURL *file = url;
    dispatch_async(dispatch_get_main_queue(), ^{
        if([listener respondsToSelector:@selector(captureOutput:didStartRecordingToOutputFileAtURL:fromConnections:)])
        {
            [listener captureOutput:owner didStartRecordingToOutputFileAtURL:file fromConnections:owner.connections];
        }
    });
}

- (void)video:(CMSampleBufferRef)sample
{
    if(_writer == nil && _problem == nil)
    {
        [self begin:sample];
    }
    if(_writer.status != AVAssetWriterStatusWriting || !_video.isReadyForMoreMediaData)
    {
        return;
    }
    if([_video appendSampleBuffer:sample])
    {
        last = CMSampleBufferGetPresentationTimeStamp(sample);
    }
}

- (void)audio:(CMSampleBufferRef)sample
{
    if(_writer.status != AVAssetWriterStatusWriting || _audio == nil || !_audio.isReadyForMoreMediaData)
    {
        return;
    }
    if(CMTimeCompare(CMSampleBufferGetPresentationTimeStamp(sample), first) < 0)
    {
        return;
    }
    [_audio appendSampleBuffer:sample];
}

- (void)finish
{
    id<AVCaptureFileOutputRecordingDelegate> listener = delegate;
    AVCaptureMovieFileOutput *owner = output;
    NSURL *file = url;
    void (^tell)(NSError *) = ^(NSError *error) {
        if(error != nil)
        {
            fprintf(stderr, "[Nyxian] camera: movie: %s\n", error.localizedDescription.UTF8String ?: "?");
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [listener captureOutput:owner didFinishRecordingToOutputFileAtURL:file fromConnections:owner.connections error:error];
        });
    };
    AVAssetWriter *writer = _writer;
    if(writer == nil || writer.status != AVAssetWriterStatusWriting)
    {
        tell(_problem ?: writer.error ?: [NSError errorWithDomain:AVFoundationErrorDomain code:AVErrorNoDataCaptured userInfo:nil]);
        return;
    }
    [_video markAsFinished];
    [_audio markAsFinished];
    [writer finishWritingWithCompletionHandler:^{
        tell(writer.status == AVAssetWriterStatusCompleted ? nil : writer.error);
    }];
}

@end

#pragma mark - A session that runs on Nyxian's camera

@interface ForkCaptureState : NSObject {
@public
    __weak AVCaptureSession *session;
    atomic_bool running;
    ForkMovie *movie;
}
- (BOOL)begin;
- (void)end;
/// Between the camera's own coordinates (0 to 1, as the sensor lies) and a preview layer's
- (CGPoint)layerPoint:(CGPoint)point on:(AVCaptureVideoPreviewLayer *)layer;
- (CGPoint)cameraPoint:(CGPoint)point on:(AVCaptureVideoPreviewLayer *)layer;
@end

/// Every state that runs, to find the one of an output or a preview layer
static NSHashTable<ForkCaptureState *> *gRunning;
static NSHashTable<AVCaptureVideoPreviewLayer *> *gPreviews;

static AVCaptureDeviceInput *ForkInput(AVCaptureSession *session, AVMediaType type)
{
    for(AVCaptureInput *input in session.inputs)
    {
        if([input isKindOfClass:AVCaptureDeviceInput.class] && [((AVCaptureDeviceInput *)input).device hasMediaType:type])
        {
            return (AVCaptureDeviceInput *)input;
        }
    }
    return nil;
}

@implementation ForkCaptureState {
    NSUInteger _generation;
    NSInteger _position;
    NSString *_lens;
    NSString *_preset;
    NSString *_codes;
    CMVideoDimensions _size;    /* of the frames, as they arrive */
    AVCaptureDevice *_device;
    uint32_t _format;
    double _angle;
    BOOL _hasCamera;
    CFTimeInterval _looked;
    NSArray<AVCaptureOutput *> *_outputs;
    NSUUID *_sound;
    CMTime _soundTime;
    CMAudioFormatDescriptionRef _soundFormat;
    atomic_int _videoBusy;
}

- (void)dealloc
{
    if(_soundFormat != NULL)
    {
        CFRelease(_soundFormat);
    }
    NSUUID *sound = _sound;
    if(sound != nil)
    {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            [ForkMicStream.shared removeConsumer:sound];
        });
    }
    if(atomic_load(&running) && _hasCamera)
    {
        [hostProcessProxy forkCamStop];
    }
}

/// Reads what the app set up. YES when the camera has to be started again for it.
- (BOOL)look
{
    AVCaptureSession *now = session;
    if(now == nil)
    {
        return NO;
    }
    _looked = CACurrentMediaTime();
    _outputs = now.outputs;
    
    AVCaptureDeviceInput *camera = ForkInput(now, AVMediaTypeVideo);
    BOOL hasCamera = camera != nil;
    if(!hasCamera && _hasCamera && atomic_load(&running))
    {
        /* between removing one camera and adding the other */
        return NO;
    }
    NSInteger position = camera.device.position;
    NSString *lens = camera.device.deviceType ?: @"";
    _device = camera.device;
    NSString *preset = now.sessionPreset ?: @"";
    uint32_t format = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange;
    double angle = 90;
    NSString *codes = @"";
    for(AVCaptureOutput *output in _outputs)
    {
        if([output isKindOfClass:AVCaptureMetadataOutput.class])
        {
            codes = [((AVCaptureMetadataOutput *)output).metadataObjectTypes componentsJoinedByString:@","] ?: @"";
        }
    }
    for(AVCaptureOutput *output in _outputs)
    {
        if([output isKindOfClass:AVCaptureVideoDataOutput.class])
        {
            NSNumber *asked = ((AVCaptureVideoDataOutput *)output).videoSettings[(NSString *)kCVPixelBufferPixelFormatTypeKey];
            if(asked != nil)
            {
                format = asked.unsignedIntValue;
            }
            AVCaptureConnection *connection = [output connectionWithMediaType:AVMediaTypeVideo];
            angle = connection != nil ? connection.videoRotationAngle : 0;
            break;
        }
    }
    BOOL changed = hasCamera != _hasCamera || position != _position || format != _format || fabs(angle - _angle) > 0.5 || ![preset isEqualToString:_preset ?: @""] || ![lens isEqualToString:_lens ?: @""] || ![codes isEqualToString:_codes ?: @""];
    _hasCamera = hasCamera;
    _position = position;
    _lens = lens;
    _preset = preset;
    _codes = codes;
    _format = format;
    _angle = angle;
    return changed;
}

/// On ForkCamQueue
- (NSString *)startCamera
{
    if(!_hasCamera)
    {
        [hostProcessProxy forkCamStop];
        return nil;
    }
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block NSString *problem = @"Nyxian did not answer.";
    [hostProcessProxy forkCamStartWithPosition:_position lens:_lens preset:_preset format:_format angle:_angle codes:_codes withReply:^(NSString *error) {
        problem = error;
        dispatch_semaphore_signal(done);
    }];
    if(dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 15 * NSEC_PER_SEC)) != 0)
    {
        [hostProcessProxy forkCamStop];
        return @"Nyxian did not answer.";
    }
    if(problem == nil)
    {
        ForkCamDeviceHook(_device);
        ForkCamDeviceApply(_device);
    }
    return problem;
}

- (BOOL)begin
{
    if(hostProcessProxy == nil)
    {
        return NO;
    }
    __block BOOL works = NO;
    ForkCamSync(^{
        if(atomic_load(&self->running))
        {
            works = YES;
            return;
        }
        [self look];
        NSString *problem = [self startCamera];
        if(problem != nil)
        {
            fprintf(stderr, "[Nyxian] camera: %s\n", problem.UTF8String ?: "?");
            return;
        }
        fprintf(stderr, "[Nyxian] camera: Nyxian captures for this app\n");
        self->_generation++;
        atomic_store(&self->running, true);
        @synchronized(gRunning)
        {
            [gRunning addObject:self];
        }
        [self startSound];
        if(self->_hasCamera)
        {
            [self readFrame:self->_generation];
        }
        works = YES;
    });
    return works;
}

- (void)end
{
    ForkCamSync(^{
        if(!atomic_load(&self->running))
        {
            return;
        }
        atomic_store(&self->running, false);
        self->_generation++;
        @synchronized(gRunning)
        {
            [gRunning removeObject:self];
        }
        ForkCamDeviceForget();
        [hostProcessProxy forkCamStop];
        [ForkMicStream.shared removeConsumer:self->_sound];
        self->_sound = nil;
        [self->movie finish];
        self->movie = nil;
    });
}

#pragma mark Picture

- (void)readFrame:(NSUInteger)generation
{
    __weak typeof(self) weakSelf = self;
    [hostProcessProxy forkCamReadWithReply:^(IOSurface *surface, NSData *codes, int64_t value, int32_t timescale, BOOL alive) {
        dispatch_async(ForkCamQueue(), ^{
            CMTime time = CMTimeMake(value, timescale > 0 ? timescale : 1);
            [weakSelf gotCodes:codes time:time generation:generation];
            [weakSelf gotFrame:surface time:time alive:alive generation:generation];
        });
    }];
}

- (void)gotFrame:(IOSurface *)surface time:(CMTime)time alive:(BOOL)alive generation:(NSUInteger)generation
{
    if(!atomic_load(&running) || _generation != generation)
    {
        return;
    }
    AVCaptureSession *now = session;
    if(now == nil || !alive)
    {
        if(!alive)
        {
            fprintf(stderr, "[Nyxian] camera: Nyxian's camera ended\n");
        }
        [self end];
        return;
    }
    if(surface != nil)
    {
        CVPixelBufferRef pixels = NULL;
        if(CVPixelBufferCreateWithIOSurface(kCFAllocatorDefault, (__bridge IOSurfaceRef)surface, NULL, &pixels) == kCVReturnSuccess && pixels != NULL)
        {
            CMVideoFormatDescriptionRef format = NULL;
            CMVideoFormatDescriptionCreateForImageBuffer(kCFAllocatorDefault, pixels, &format);
            CMSampleTimingInfo timing = { .duration = kCMTimeInvalid, .presentationTimeStamp = time, .decodeTimeStamp = kCMTimeInvalid };
            CMSampleBufferRef sample = NULL;
            if(format != NULL && CMSampleBufferCreateReadyWithImageBuffer(kCFAllocatorDefault, pixels, format, &timing, &sample) == noErr && sample != NULL)
            {
                [self deliver:sample from:now];
                CFRelease(sample);
            }
            if(format != NULL)
            {
                CFRelease(format);
            }
            CVPixelBufferRelease(pixels);
        }
    }
    
    /* the app may have changed camera, outputs or rotation */
    if(CACurrentMediaTime() - _looked > 0.25 && [self look])
    {
        NSString *problem = [self startCamera];
        if(problem != nil)
        {
            fprintf(stderr, "[Nyxian] camera: %s\n", problem.UTF8String ?: "?");
            [self end];
            return;
        }
    }
    [self readFrame:generation];
}

- (void)gotCodes:(NSData *)codes time:(CMTime)time generation:(NSUInteger)generation
{
    if(codes == nil || !atomic_load(&running) || _generation != generation)
    {
        return;
    }
    for(AVCaptureOutput *output in _outputs)
    {
        if(![output isKindOfClass:AVCaptureMetadataOutput.class])
        {
            continue;
        }
        AVCaptureMetadataOutput *reader = (AVCaptureMetadataOutput *)output;
        id<AVCaptureMetadataOutputObjectsDelegate> listener = reader.metadataObjectsDelegate;
        dispatch_queue_t queue = reader.metadataObjectsCallbackQueue;
        if(listener == nil || queue == nil || ![listener respondsToSelector:@selector(captureOutput:didOutputMetadataObjects:fromConnection:)])
        {
            continue;
        }
        NSArray<AVMetadataObject *> *objects = ForkCodesMake(codes, reader.metadataObjectTypes, reader.rectOfInterest, time);
        AVCaptureConnection *connection = reader.connections.firstObject;
        dispatch_async(queue, ^{
            [listener captureOutput:reader didOutputMetadataObjects:objects fromConnection:connection];
        });
    }
}

#pragma mark Points

/// How the picture lies in a layer: its size there and the turn from the sensor's position
- (CGSize)picture:(AVCaptureVideoPreviewLayer *)layer turn:(int *)turn
{
    AVCaptureConnection *connection = layer.connection;
    double shown = connection != nil ? connection.videoRotationAngle : 90;
    *turn = ((int)lround(shown / 90.0) % 4 + 4) % 4;
    BOOL arrivesSideways = ((int)lround(_angle / 90.0)) % 2 != 0;
    CGSize sensor = _size.width > 0 ? CGSizeMake(arrivesSideways ? _size.height : _size.width, arrivesSideways ? _size.width : _size.height) : CGSizeMake(16, 9);
    CGSize picture = *turn % 2 != 0 ? CGSizeMake(sensor.height, sensor.width) : sensor;
    CGSize room = layer.bounds.size;
    if([layer.videoGravity isEqualToString:AVLayerVideoGravityResize])
    {
        return room;
    }
    double across = room.width / picture.width;
    double down = room.height / picture.height;
    double scale = [layer.videoGravity isEqualToString:AVLayerVideoGravityResizeAspectFill] ? MAX(across, down) : MIN(across, down);
    return CGSizeMake(picture.width * scale, picture.height * scale);
}

- (CGPoint)layerPoint:(CGPoint)point on:(AVCaptureVideoPreviewLayer *)layer
{
    int turn = 0;
    CGSize picture = [self picture:layer turn:&turn];
    double x = point.x, y = point.y;
    switch(turn)
    {
        case 1: x = 1 - point.y; y = point.x; break;
        case 2: x = 1 - point.x; y = 1 - point.y; break;
        case 3: x = point.y; y = 1 - point.x; break;
        default: break;
    }
    if(_position == AVCaptureDevicePositionFront)
    {
        x = 1 - x;
    }
    CGRect bounds = layer.bounds;
    return CGPointMake(CGRectGetMidX(bounds) + (x - 0.5) * picture.width, CGRectGetMidY(bounds) + (y - 0.5) * picture.height);
}

- (CGPoint)cameraPoint:(CGPoint)point on:(AVCaptureVideoPreviewLayer *)layer
{
    int turn = 0;
    CGSize picture = [self picture:layer turn:&turn];
    if(picture.width <= 0 || picture.height <= 0)
    {
        return CGPointMake(0.5, 0.5);
    }
    CGRect bounds = layer.bounds;
    double x = (point.x - CGRectGetMidX(bounds)) / picture.width + 0.5;
    double y = (point.y - CGRectGetMidY(bounds)) / picture.height + 0.5;
    if(_position == AVCaptureDevicePositionFront)
    {
        x = 1 - x;
    }
    switch(turn)
    {
        case 1: return CGPointMake(y, 1 - x);
        case 2: return CGPointMake(1 - x, 1 - y);
        case 3: return CGPointMake(1 - y, x);
        default: return CGPointMake(x, y);
    }
}

- (void)deliver:(CMSampleBufferRef)sample from:(AVCaptureSession *)now
{
    _size = CMVideoFormatDescriptionGetDimensions(CMSampleBufferGetFormatDescription(sample));
    [movie video:sample];
    
    for(AVCaptureOutput *output in _outputs)
    {
        if(![output isKindOfClass:AVCaptureVideoDataOutput.class])
        {
            continue;
        }
        AVCaptureVideoDataOutput *data = (AVCaptureVideoDataOutput *)output;
        id<AVCaptureVideoDataOutputSampleBufferDelegate> listener = data.sampleBufferDelegate;
        dispatch_queue_t queue = data.sampleBufferCallbackQueue;
        if(listener == nil || queue == nil || ![listener respondsToSelector:@selector(captureOutput:didOutputSampleBuffer:fromConnection:)])
        {
            continue;
        }
        /* a slow app loses frames instead of piling them up */
        if(atomic_load(&_videoBusy) >= (data.alwaysDiscardsLateVideoFrames ? 1 : 4))
        {
            continue;
        }
        atomic_fetch_add(&_videoBusy, 1);
        AVCaptureConnection *connection = [data connectionWithMediaType:AVMediaTypeVideo];
        CFRetain(sample);
        dispatch_async(queue, ^{
            [listener captureOutput:data didOutputSampleBuffer:sample fromConnection:connection];
            CFRelease(sample);
            atomic_fetch_sub(&self->_videoBusy, 1);
        });
    }
    
    NSArray<AVCaptureVideoPreviewLayer *> *layers = nil;
    @synchronized(gPreviews)
    {
        layers = gPreviews.allObjects;
    }
    if(layers.count == 0)
    {
        return;
    }
    double angle = _angle;
    BOOL mirror = _position == AVCaptureDevicePositionFront;
    /* its own copy: this attachment is only for the layer */
    CMSampleBufferRef shown = NULL;
    if(CMSampleBufferCreateCopy(kCFAllocatorDefault, sample, &shown) != noErr || shown == NULL)
    {
        return;
    }
    CFArrayRef attachments = CMSampleBufferGetSampleAttachmentsArray(shown, true);
    if(attachments != NULL && CFArrayGetCount(attachments) > 0)
    {
        CFDictionarySetValue((CFMutableDictionaryRef)CFArrayGetValueAtIndex(attachments, 0), kCMSampleAttachmentKey_DisplayImmediately, kCFBooleanTrue);
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        for(AVCaptureVideoPreviewLayer *layer in layers)
        {
            if(layer.session == now && atomic_load(&self->running))
            {
                [self show:shown on:layer angle:angle mirror:mirror];
            }
        }
        CFRelease(shown);
    });
}

/// On the main thread
- (void)show:(CMSampleBufferRef)sample on:(AVCaptureVideoPreviewLayer *)layer angle:(double)angle mirror:(BOOL)mirror
{
    AVSampleBufferDisplayLayer *display = objc_getAssociatedObject(layer, &kForkPreviewKey);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if(display == nil)
    {
        display = [AVSampleBufferDisplayLayer layer];
        objc_setAssociatedObject(layer, &kForkPreviewKey, display, OBJC_ASSOCIATION_RETAIN);
        [layer insertSublayer:display atIndex:0];
        layer.masksToBounds = YES;
    }
    AVCaptureConnection *connection = layer.connection;
    double turn = fmod((connection != nil ? connection.videoRotationAngle : 90) - angle + 360, 360);
    CGSize size = layer.bounds.size;
    BOOL sideways = fabs(turn - 90) < 1 || fabs(turn - 270) < 1;
    CGAffineTransform transform = CGAffineTransformMakeRotation(turn * M_PI / 180.0);
    if(mirror)
    {
        transform = CGAffineTransformConcat(transform, CGAffineTransformMakeScale(-1, 1));
    }
    display.affineTransform = CGAffineTransformIdentity;
    display.bounds = CGRectMake(0, 0, sideways ? size.height : size.width, sideways ? size.width : size.height);
    display.position = CGPointMake(CGRectGetMidX(layer.bounds), CGRectGetMidY(layer.bounds));
    display.affineTransform = transform;
    display.videoGravity = layer.videoGravity;
    [CATransaction commit];
    
    AVSampleBufferVideoRenderer *renderer = display.sampleBufferRenderer;
    if(renderer.status == AVQueuedSampleBufferRenderingStatusFailed || renderer.requiresFlushToResumeDecoding)
    {
        [renderer flush];
    }
    [renderer enqueueSampleBuffer:sample];
}

#pragma mark Sound

- (void)startSound
{
    AVCaptureSession *now = session;
    if(now == nil || ForkInput(now, AVMediaTypeAudio) == nil)
    {
        return;
    }
    _soundTime = kCMTimeInvalid;
    __weak typeof(self) weakSelf = self;
    _sound = [ForkMicStream.shared addConsumer:^(const float *samples, NSUInteger count) {
        NSMutableData *pcm = [NSMutableData dataWithLength:count * sizeof(int16_t)];
        int16_t *out = pcm.mutableBytes;
        for(NSUInteger i = 0; i < count; i++)
        {
            float value = samples[i] * 32767.0f;
            out[i] = (int16_t)(value > 32767.0f ? 32767.0f : (value < -32768.0f ? -32768.0f : value));
        }
        double rate = ForkMicStream.shared.sampleRate;
        CMTime arrived = CMClockGetTime(CMClockGetHostTimeClock());
        dispatch_async(ForkCamQueue(), ^{
            [weakSelf gotSound:pcm count:count rate:rate arrived:arrived];
        });
    } ended:^{
        dispatch_async(ForkCamQueue(), ^{
            __strong typeof(weakSelf) me = weakSelf;
            if(me != nil)
            {
                me->_sound = nil;
            }
        });
    }];
    if(_sound == nil)
    {
        fprintf(stderr, "[Nyxian] camera: without sound\n");
    }
}

- (void)gotSound:(NSData *)pcm count:(NSUInteger)count rate:(double)rate arrived:(CMTime)arrived
{
    if(!atomic_load(&running) || count == 0)
    {
        return;
    }
    int32_t scale = (int32_t)rate;
    if(_soundFormat == NULL)
    {
        AudioStreamBasicDescription description = {
            .mSampleRate = rate,
            .mFormatID = kAudioFormatLinearPCM,
            .mFormatFlags = kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
            .mBytesPerPacket = 2,
            .mFramesPerPacket = 1,
            .mBytesPerFrame = 2,
            .mChannelsPerFrame = 1,
            .mBitsPerChannel = 16,
        };
        if(CMAudioFormatDescriptionCreate(kCFAllocatorDefault, &description, 0, NULL, 0, NULL, NULL, &_soundFormat) != noErr)
        {
            return;
        }
    }
    
    /* one continuous line of time, set again only after a real gap */
    CMTime length = CMTimeMake((int64_t)count, scale);
    CMTime start = CMTimeConvertScale(CMTimeSubtract(arrived, length), scale, kCMTimeRoundingMethod_Default);
    if(!CMTIME_IS_VALID(_soundTime) || fabs(CMTimeGetSeconds(CMTimeSubtract(start, _soundTime))) > 0.25)
    {
        _soundTime = start;
    }
    
    CMBlockBufferRef block = NULL;
    if(CMBlockBufferCreateWithMemoryBlock(kCFAllocatorDefault, NULL, pcm.length, kCFAllocatorDefault, NULL, 0, pcm.length, kCMBlockBufferAssureMemoryNowFlag, &block) != kCMBlockBufferNoErr || block == NULL)
    {
        return;
    }
    CMSampleBufferRef sample = NULL;
    if(CMBlockBufferReplaceDataBytes(pcm.bytes, block, 0, pcm.length) == kCMBlockBufferNoErr)
    {
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(kCFAllocatorDefault, block, _soundFormat, (CMItemCount)count, _soundTime, NULL, &sample);
    }
    CFRelease(block);
    if(sample == NULL)
    {
        return;
    }
    _soundTime = CMTimeAdd(_soundTime, length);
    
    [movie audio:sample];
    for(AVCaptureOutput *output in _outputs)
    {
        if(![output isKindOfClass:AVCaptureAudioDataOutput.class])
        {
            continue;
        }
        AVCaptureAudioDataOutput *data = (AVCaptureAudioDataOutput *)output;
        id<AVCaptureAudioDataOutputSampleBufferDelegate> listener = data.sampleBufferDelegate;
        dispatch_queue_t queue = data.sampleBufferCallbackQueue;
        if(listener == nil || queue == nil || ![listener respondsToSelector:@selector(captureOutput:didOutputSampleBuffer:fromConnection:)])
        {
            continue;
        }
        AVCaptureConnection *connection = [data connectionWithMediaType:AVMediaTypeAudio];
        CFRetain(sample);
        dispatch_async(queue, ^{
            [listener captureOutput:data didOutputSampleBuffer:sample fromConnection:connection];
            CFRelease(sample);
        });
    }
    CFRelease(sample);
}

#pragma mark Movie

- (void)startMovie:(AVCaptureMovieFileOutput *)output url:(NSURL *)url delegate:(id<AVCaptureFileOutputRecordingDelegate>)delegate
{
    dispatch_async(ForkCamQueue(), ^{
        if(self->movie != nil)
        {
            return;
        }
        ForkMovie *next = [[ForkMovie alloc] init];
        next->output = output;
        next->url = url;
        next->delegate = delegate;
        next->wantsSound = self->_sound != nil;
        next->first = kCMTimeZero;
        next->last = kCMTimeZero;
        AVCaptureConnection *connection = [output connectionWithMediaType:AVMediaTypeVideo];
        double wanted = connection != nil ? connection.videoRotationAngle : 90;
        next->angle = fmod(wanted - self->_angle + 360, 360);
        self->movie = next;
    });
}

- (void)stopMovie
{
    dispatch_async(ForkCamQueue(), ^{
        [self->movie finish];
        self->movie = nil;
    });
}

@end

static ForkCaptureState *ForkCaptureOfOutput(AVCaptureOutput *output)
{
    NSArray<ForkCaptureState *> *states = nil;
    @synchronized(gRunning)
    {
        states = gRunning.allObjects;
    }
    for(ForkCaptureState *state in states)
    {
        AVCaptureSession *session = state->session;
        if(session != nil && [session.outputs containsObject:output])
        {
            return state;
        }
    }
    return nil;
}

BOOL ForkCamIsOn(void)
{
    if(gRunning == nil)
    {
        return NO;
    }
    @synchronized(gRunning)
    {
        return gRunning.allObjects.count > 0;
    }
}

static ForkCaptureState *ForkCaptureOfLayer(AVCaptureVideoPreviewLayer *layer)
{
    AVCaptureSession *session = layer.session;
    if(session == nil)
    {
        return nil;
    }
    ForkCaptureState *state = objc_getAssociatedObject(session, &kForkSessionKey);
    return state != nil && atomic_load(&state->running) ? state : nil;
}

#pragma mark - Photos

static void ForkPhotoTake(AVCapturePhotoOutput *output, AVCapturePhotoSettings *settings, id<AVCapturePhotoCaptureDelegate> delegate)
{
    AVCaptureConnection *connection = [output connectionWithMediaType:AVMediaTypeVideo];
    double angle = connection != nil ? connection.videoRotationAngle : 90;
    NSString *codec = settings.format[AVVideoCodecKey];
    BOOL jpeg = codec == nil || [codec isEqualToString:AVVideoCodecTypeJPEG];
    AVCaptureResolvedPhotoSettings *resolved = ForkPhotoSettingsMake(settings, (CMVideoDimensions){ 0, 0 });
    dispatch_async(dispatch_get_main_queue(), ^{
        if([delegate respondsToSelector:@selector(captureOutput:willBeginCaptureForResolvedSettings:)])
        {
            [delegate captureOutput:output willBeginCaptureForResolvedSettings:resolved];
        }
        if([delegate respondsToSelector:@selector(captureOutput:willCapturePhotoForResolvedSettings:)])
        {
            [delegate captureOutput:output willCapturePhotoForResolvedSettings:resolved];
        }
    });
    [hostProcessProxy forkCamPhotoWithFlash:settings.flashMode jpeg:jpeg angle:angle withReply:^(NSData *data, NSString *problem) {
        CMTime time = CMClockGetTime(CMClockGetHostTimeClock());
        NSError *error = nil;
        if(data == nil)
        {
            fprintf(stderr, "[Nyxian] camera: photo: %s\n", problem.UTF8String ?: "?");
            error = [NSError errorWithDomain:AVFoundationErrorDomain code:AVErrorUnknown userInfo:@{ NSLocalizedDescriptionKey: problem ?: @"The photo failed." }];
        }
        AVCapturePhoto *photo = ForkPhotoMake(data ?: NSData.data, settings, time);
        dispatch_async(dispatch_get_main_queue(), ^{
            if([delegate respondsToSelector:@selector(captureOutput:didCapturePhotoForResolvedSettings:)])
            {
                [delegate captureOutput:output didCapturePhotoForResolvedSettings:photo.resolvedSettings];
            }
            if([delegate respondsToSelector:@selector(captureOutput:didFinishProcessingPhoto:error:)])
            {
                [delegate captureOutput:output didFinishProcessingPhoto:photo error:error];
            }
            if([delegate respondsToSelector:@selector(captureOutput:didFinishCaptureForResolvedSettings:error:)])
            {
                [delegate captureOutput:output didFinishCaptureForResolvedSettings:photo.resolvedSettings error:error];
            }
        });
    }];
}

#pragma mark - Hooks

static void (*orig_photoCapture)(AVCapturePhotoOutput *, SEL, AVCapturePhotoSettings *, id<AVCapturePhotoCaptureDelegate>);
static CGPoint (*orig_layerToCamera)(AVCaptureVideoPreviewLayer *, SEL, CGPoint);
static CGPoint (*orig_cameraToLayer)(AVCaptureVideoPreviewLayer *, SEL, CGPoint);
static CGRect (*orig_layerRectToOutput)(AVCaptureVideoPreviewLayer *, SEL, CGRect);
static CGRect (*orig_outputRectToLayer)(AVCaptureVideoPreviewLayer *, SEL, CGRect);
static AVMetadataObject *(*orig_transformedObject)(AVCaptureVideoPreviewLayer *, SEL, AVMetadataObject *);

static void hook_photoCapture(AVCapturePhotoOutput *self, SEL _cmd, AVCapturePhotoSettings *settings, id<AVCapturePhotoCaptureDelegate> delegate)
{
    if(ForkCaptureOfOutput(self) == nil)
    {
        orig_photoCapture(self, _cmd, settings, delegate);
        return;
    }
    ForkPhotoTake(self, settings, delegate);
}

static CGRect ForkRect(CGPoint a, CGPoint b)
{
    return CGRectMake(MIN(a.x, b.x), MIN(a.y, b.y), fabs(a.x - b.x), fabs(a.y - b.y));
}

static CGPoint hook_layerToCamera(AVCaptureVideoPreviewLayer *self, SEL _cmd, CGPoint point)
{
    ForkCaptureState *state = ForkCaptureOfLayer(self);
    return state != nil ? [state cameraPoint:point on:self] : orig_layerToCamera(self, _cmd, point);
}

static CGPoint hook_cameraToLayer(AVCaptureVideoPreviewLayer *self, SEL _cmd, CGPoint point)
{
    ForkCaptureState *state = ForkCaptureOfLayer(self);
    return state != nil ? [state layerPoint:point on:self] : orig_cameraToLayer(self, _cmd, point);
}

static CGRect hook_layerRectToOutput(AVCaptureVideoPreviewLayer *self, SEL _cmd, CGRect rect)
{
    ForkCaptureState *state = ForkCaptureOfLayer(self);
    if(state == nil)
    {
        return orig_layerRectToOutput(self, _cmd, rect);
    }
    return ForkRect([state cameraPoint:rect.origin on:self], [state cameraPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMaxY(rect)) on:self]);
}

static CGRect hook_outputRectToLayer(AVCaptureVideoPreviewLayer *self, SEL _cmd, CGRect rect)
{
    ForkCaptureState *state = ForkCaptureOfLayer(self);
    if(state == nil)
    {
        return orig_outputRectToLayer(self, _cmd, rect);
    }
    return ForkRect([state layerPoint:rect.origin on:self], [state layerPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMaxY(rect)) on:self]);
}

static AVMetadataObject *hook_transformedObject(AVCaptureVideoPreviewLayer *self, SEL _cmd, AVMetadataObject *object)
{
    ForkCaptureState *state = ForkCaptureOfLayer(self);
    AVMetadataObject *moved = state != nil ? ForkCodeMoved(object, ^CGPoint(CGPoint point) {
        return [state layerPoint:point on:self];
    }) : nil;
    return moved ?: orig_transformedObject(self, _cmd, object);
}

static void (*orig_sessionStart)(AVCaptureSession *, SEL);
static void (*orig_sessionStop)(AVCaptureSession *, SEL);
static BOOL (*orig_sessionIsRunning)(AVCaptureSession *, SEL);
static BOOL (*orig_sessionIsInterrupted)(AVCaptureSession *, SEL);
static void (*orig_movieStart)(AVCaptureMovieFileOutput *, SEL, NSURL *, id<AVCaptureFileOutputRecordingDelegate>);
static void (*orig_movieStop)(AVCaptureMovieFileOutput *, SEL);
static BOOL (*orig_movieIsRecording)(AVCaptureMovieFileOutput *, SEL);
static CMTime (*orig_movieDuration)(AVCaptureMovieFileOutput *, SEL);
static void (*orig_previewSetSession)(AVCaptureVideoPreviewLayer *, SEL, AVCaptureSession *);
static id (*orig_previewInit)(AVCaptureVideoPreviewLayer *, SEL, AVCaptureSession *);

static ForkCaptureState *ForkCaptureGet(AVCaptureSession *session, BOOL create)
{
    @synchronized(session)
    {
        ForkCaptureState *state = objc_getAssociatedObject(session, &kForkSessionKey);
        if(state == nil && create)
        {
            state = [[ForkCaptureState alloc] init];
            state->session = session;
            objc_setAssociatedObject(session, &kForkSessionKey, state, OBJC_ASSOCIATION_RETAIN);
        }
        return state;
    }
}

static BOOL ForkCaptureRuns(AVCaptureSession *session)
{
    ForkCaptureState *state = ForkCaptureGet(session, NO);
    return state != nil && atomic_load(&state->running);
}

static BOOL ForkCaptureTake(AVCaptureSession *session)
{
    ForkCaptureState *state = ForkCaptureGet(session, YES);
    [session willChangeValueForKey:@"running"];
    BOOL works = [state begin];
    [session didChangeValueForKey:@"running"];
    return works;
}

/// iOS stopped a session it had let start: Nyxian goes on with it
static void ForkCaptureRescue(AVCaptureSession *session)
{
    if(session == nil || ForkCaptureRuns(session) || [session isKindOfClass:AVCaptureMultiCamSession.class])
    {
        return;
    }
    fprintf(stderr, "[Nyxian] camera: iOS does not let this process use the camera\n");
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        orig_sessionStop(session, @selector(stopRunning));
        ForkCaptureTake(session);
    });
}

static void hook_sessionStart(AVCaptureSession *self, SEL _cmd)
{
    if(ForkCaptureRuns(self))
    {
        return;
    }
    if([self isKindOfClass:AVCaptureMultiCamSession.class])
    {
        orig_sessionStart(self, _cmd);
        return;
    }
    if(ForkInput(self, AVMediaTypeAudio) != nil && ForkCaptureTake(self))
    {
        return;
    }
    orig_sessionStart(self, _cmd);
    if(ForkInput(self, AVMediaTypeVideo) == nil)
    {
        return;
    }
    __weak AVCaptureSession *weakSession = self;
    if(!orig_sessionIsRunning(self, @selector(isRunning)))
    {
        ForkCaptureRescue(self);
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        AVCaptureSession *session = weakSession;
        /* running says NO once the app itself stopped it: only an interruption counts here */
        if(session != nil && orig_sessionIsInterrupted(session, @selector(isInterrupted)))
        {
            ForkCaptureRescue(session);
        }
    });
}

static void hook_sessionStop(AVCaptureSession *self, SEL _cmd)
{
    if(!ForkCaptureRuns(self))
    {
        orig_sessionStop(self, _cmd);
        return;
    }
    [self willChangeValueForKey:@"running"];
    [ForkCaptureGet(self, NO) end];
    [self didChangeValueForKey:@"running"];
}

static BOOL hook_sessionIsRunning(AVCaptureSession *self, SEL _cmd)
{
    return ForkCaptureRuns(self) || orig_sessionIsRunning(self, _cmd);
}

static BOOL hook_sessionIsInterrupted(AVCaptureSession *self, SEL _cmd)
{
    return !ForkCaptureRuns(self) && orig_sessionIsInterrupted(self, _cmd);
}

static void hook_movieStart(AVCaptureMovieFileOutput *self, SEL _cmd, NSURL *url, id<AVCaptureFileOutputRecordingDelegate> delegate)
{
    ForkCaptureState *state = ForkCaptureOfOutput(self);
    if(state == nil)
    {
        orig_movieStart(self, _cmd, url, delegate);
        return;
    }
    [state startMovie:self url:url delegate:delegate];
}

static void hook_movieStop(AVCaptureMovieFileOutput *self, SEL _cmd)
{
    ForkCaptureState *state = ForkCaptureOfOutput(self);
    if(state == nil)
    {
        orig_movieStop(self, _cmd);
        return;
    }
    [state stopMovie];
}

static BOOL hook_movieIsRecording(AVCaptureMovieFileOutput *self, SEL _cmd)
{
    ForkCaptureState *state = ForkCaptureOfOutput(self);
    if(state == nil)
    {
        return orig_movieIsRecording(self, _cmd);
    }
    __block BOOL recording = NO;
    ForkCamSync(^{
        recording = state->movie != nil && state->movie->output == self;
    });
    return recording;
}

static CMTime hook_movieDuration(AVCaptureMovieFileOutput *self, SEL _cmd)
{
    ForkCaptureState *state = ForkCaptureOfOutput(self);
    if(state == nil)
    {
        return orig_movieDuration(self, _cmd);
    }
    __block CMTime duration = kCMTimeZero;
    ForkCamSync(^{
        if(state->movie != nil)
        {
            duration = CMTimeSubtract(state->movie->last, state->movie->first);
        }
    });
    return duration;
}

static void ForkPreviewKeep(AVCaptureVideoPreviewLayer *layer)
{
    if(layer == nil)
    {
        return;
    }
    @synchronized(gPreviews)
    {
        [gPreviews addObject:layer];
    }
}

static void hook_previewSetSession(AVCaptureVideoPreviewLayer *self, SEL _cmd, AVCaptureSession *session)
{
    orig_previewSetSession(self, _cmd, session);
    ForkPreviewKeep(self);
}

static id hook_previewInit(AVCaptureVideoPreviewLayer *self, SEL _cmd, AVCaptureSession *session)
{
    id layer = orig_previewInit(self, _cmd, session);
    ForkPreviewKeep(layer);
    return layer;
}

#define FORK_HOOK(cls, sel, name) ForkHook(cls, sel, (IMP)hook_##name, (IMP *)&orig_##name)

void ForkCamGuestInit(void)
{
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        gRunning = [NSHashTable weakObjectsHashTable];
        gPreviews = [NSHashTable weakObjectsHashTable];
        
        Class session = AVCaptureSession.class;
        Class movie = AVCaptureMovieFileOutput.class;
        Class preview = AVCaptureVideoPreviewLayer.class;
        BOOL ready = FORK_HOOK(session, @selector(isRunning), sessionIsRunning)
                  && FORK_HOOK(session, @selector(isInterrupted), sessionIsInterrupted)
                  && FORK_HOOK(session, @selector(stopRunning), sessionStop)
                  && FORK_HOOK(movie, @selector(isRecording), movieIsRecording)
                  && FORK_HOOK(movie, @selector(recordedDuration), movieDuration)
                  && FORK_HOOK(movie, @selector(stopRecording), movieStop)
                  && FORK_HOOK(movie, @selector(startRecordingToOutputFileURL:recordingDelegate:), movieStart)
                  && FORK_HOOK(preview, @selector(setSession:), previewSetSession)
                  && FORK_HOOK(preview, @selector(initWithSession:), previewInit);
        if(!ready)
        {
            return;
        }
        FORK_HOOK(session, @selector(startRunning), sessionStart);
        FORK_HOOK(AVCapturePhotoOutput.class, @selector(capturePhotoWithSettings:delegate:), photoCapture);
        FORK_HOOK(preview, @selector(captureDevicePointOfInterestForPoint:), layerToCamera);
        FORK_HOOK(preview, @selector(pointForCaptureDevicePointOfInterest:), cameraToLayer);
        FORK_HOOK(preview, @selector(metadataOutputRectOfInterestForRect:), layerRectToOutput);
        FORK_HOOK(preview, @selector(rectForMetadataOutputRectOfInterest:), outputRectToLayer);
        FORK_HOOK(preview, @selector(transformedMetadataObjectForMetadataObject:), transformedObject);
        
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserverForName:AVCaptureSessionWasInterruptedNotification object:nil queue:nil usingBlock:^(NSNotification *notification) {
            NSNumber *reason = notification.userInfo[AVCaptureSessionInterruptionReasonKey];
            if(reason.integerValue == AVCaptureSessionInterruptionReasonVideoDeviceNotAvailableInBackground
               || reason.integerValue == AVCaptureSessionInterruptionReasonVideoDeviceNotAvailableWithMultipleForegroundApps)
            {
                ForkCaptureRescue(notification.object);
            }
        }];
        [center addObserverForName:AVCaptureSessionRuntimeErrorNotification object:nil queue:nil usingBlock:^(NSNotification *notification) {
            ForkCaptureRescue(notification.object);
        }];
    });
}

#endif /* !HOST_ENV */
