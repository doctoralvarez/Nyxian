/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-12-20): records from the AirPods (any Bluetooth microphone) when
    they are connected, with their high quality recording on iOS 26 or later,
    and moves to them if they connect while an app records.
  - 1.0.0 (2026-12-20): records for the apps that run inside Nyxian
    (see ForkMicHost.h).
*/

#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>
#import <LindChain/ProcEnvironment/Server/ForkMicHost.h>
#import <os/lock.h>

static const double kForkMicRate = 48000.0;
/* 10 s: an app that stops reading does not make Nyxian grow */
static const NSUInteger kForkMicMaxBytes = 48000 * sizeof(float) * 10;
/* an app that stopped reading for this long (seconds) no longer holds the microphone */
static const CFTimeInterval kForkMicIdle = 8.0;

@interface ForkMicClient ()

- (void)appendSamples:(const float *)samples count:(NSUInteger)count;
- (void)end;
- (BOOL)isWaiting;

@end

@interface ForkMicRecorder : NSObject

+ (instancetype)shared;
- (void)addClient:(ForkMicClient *)client reply:(void (^)(NSString *error))reply;
- (void)removeClient:(ForkMicClient *)client;

@end

@implementation ForkMicRecorder {
    dispatch_queue_t _queue;
    dispatch_source_t _watch;
    AVAudioEngine *_engine;
    AVAudioConverter *_converter;
    AVAudioFormat *_outputFormat;
    NSString *_previousCategory;
    AVAudioSessionMode _previousMode;
    AVAudioSessionCategoryOptions _previousOptions;
    os_unfair_lock _lock;
    NSHashTable<ForkMicClient *> *_clients; /* weak, under _lock */
}

+ (instancetype)shared
{
    static ForkMicRecorder *shared = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        shared = [[ForkMicRecorder alloc] init];
    });
    return shared;
}

- (instancetype)init
{
    self = [super init];
    if(self)
    {
        _queue = dispatch_queue_create("com.doctoralvarez.nyxian.microphone", DISPATCH_QUEUE_SERIAL);
        _lock = OS_UNFAIR_LOCK_INIT;
        _clients = [NSHashTable weakObjectsHashTable];
        _outputFormat = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32 sampleRate:kForkMicRate channels:1 interleaved:NO];
        
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserver:self selector:@selector(configurationChanged:) name:AVAudioEngineConfigurationChangeNotification object:nil];
        [center addObserver:self selector:@selector(routeChanged:) name:AVAudioSessionRouteChangeNotification object:nil];
        [center addObserver:self selector:@selector(interrupted:) name:AVAudioSessionInterruptionNotification object:nil];
    }
    return self;
}

- (NSArray<ForkMicClient *> *)currentClients
{
    os_unfair_lock_lock(&_lock);
    NSArray<ForkMicClient *> *all = _clients.allObjects;
    os_unfair_lock_unlock(&_lock);
    return all;
}

- (void)addClient:(ForkMicClient *)client reply:(void (^)(NSString *error))reply
{
    [AVAudioApplication requestRecordPermissionWithCompletionHandler:^(BOOL granted) {
        dispatch_async(self->_queue, ^{
            if(!granted)
            {
                reply(@"Nyxian has no microphone permission (Settings > Privacy & Security > Microphone).");
                return;
            }
            NSString *error = self->_engine != nil ? nil : [self startRecording];
            if(error == nil)
            {
                os_unfair_lock_lock(&self->_lock);
                [self->_clients addObject:client];
                os_unfair_lock_unlock(&self->_lock);
                [self watch];
            }
            reply(error);
        });
    }];
}

- (void)removeClient:(ForkMicClient *)client
{
    dispatch_async(_queue, ^{
        os_unfair_lock_lock(&self->_lock);
        [self->_clients removeObject:client];
        NSUInteger left = self->_clients.allObjects.count;
        os_unfair_lock_unlock(&self->_lock);
        if(left == 0)
        {
            [self stopRecording];
        }
    });
}

#pragma mark - Recording (on _queue)

/// nil when it records
- (NSString *)startRecording
{
    AVAudioSession *session = AVAudioSession.sharedInstance;
    if(_previousCategory == nil)
    {
        _previousCategory = session.category;
        _previousMode = session.mode;
        _previousOptions = session.categoryOptions;
    }
    
    /* first mixing, so the app's own audio session is not interrupted */
    const AVAudioSessionCategoryOptions common = AVAudioSessionCategoryOptionDefaultToSpeaker
        | (AVAudioSessionCategoryOptions)0x4 /* AllowBluetoothHFP: AirPods as the microphone */
        | AVAudioSessionCategoryOptionAllowBluetoothA2DP;
    AVAudioSessionCategoryOptions best = common;
    if(@available(iOS 26.0, *))
    {
        best |= AVAudioSessionCategoryOptionBluetoothHighQualityRecording;
    }
    const AVAudioSessionCategoryOptions tries[] = {
        best | AVAudioSessionCategoryOptionMixWithOthers,
        common | AVAudioSessionCategoryOptionMixWithOthers,
        common,
        AVAudioSessionCategoryOptionDefaultToSpeaker,
    };
    NSString *problem = nil;
    for(NSUInteger i = 0; i < sizeof(tries) / sizeof(tries[0]); i++)
    {
        problem = [self startEngineWithOptions:tries[i]];
        if(problem == nil)
        {
            NSLog(@"ForkMic: recording for an app");
            return nil;
        }
        NSLog(@"ForkMic: try %lu: %@", (unsigned long)(i + 1), problem);
    }
    [self restoreSession];
    return problem;
}

- (NSString *)startEngineWithOptions:(AVAudioSessionCategoryOptions)options
{
    AVAudioSession *session = AVAudioSession.sharedInstance;
    NSError *error = nil;
    if(![session setCategory:AVAudioSessionCategoryPlayAndRecord mode:AVAudioSessionModeDefault options:options error:&error])
    {
        return [NSString stringWithFormat:@"Nyxian: audio session category: %@", error.localizedDescription];
    }
    if(![session setActive:YES error:&error])
    {
        return [NSString stringWithFormat:@"Nyxian: audio session: %@", error.localizedDescription];
    }
    
    for(AVAudioSessionPortDescription *port in session.availableInputs)
    {
        if([port.portType isEqualToString:AVAudioSessionPortBluetoothHFP] || [port.portType isEqualToString:AVAudioSessionPortBluetoothLE])
        {
            [session setPreferredInput:port error:nil];
            break;
        }
    }
    NSLog(@"ForkMic: microphone: %@", session.currentRoute.inputs.firstObject.portName);
    
    AVAudioEngine *engine = [[AVAudioEngine alloc] init];
    AVAudioInputNode *input = engine.inputNode;
    AVAudioFormat *format = [input outputFormatForBus:0];
    if(format == nil || format.sampleRate <= 0 || format.channelCount == 0)
    {
        return @"Nyxian: no microphone available.";
    }
    AVAudioConverter *converter = [[AVAudioConverter alloc] initFromFormat:format toFormat:_outputFormat];
    if(converter == nil)
    {
        return @"Nyxian: the microphone's format is not supported.";
    }
    converter.downmix = format.channelCount > 1;
    
    @try
    {
        __weak typeof(self) weakSelf = self;
        [input installTapOnBus:0 bufferSize:1024 format:format block:^(AVAudioPCMBuffer *buffer, AVAudioTime *when) {
            [weakSelf deliver:buffer converter:converter];
        }];
        [engine prepare];
        if(![engine startAndReturnError:&error])
        {
            [input removeTapOnBus:0];
            return [NSString stringWithFormat:@"Nyxian: recording: %@", error.localizedDescription];
        }
    }
    @catch(NSException *exception)
    {
        return [NSString stringWithFormat:@"Nyxian: recording: %@", exception.reason];
    }
    
    _engine = engine;
    _converter = converter;
    return nil;
}

- (void)stopEngine
{
    if(_engine == nil)
    {
        return;
    }
    @try
    {
        [_engine.inputNode removeTapOnBus:0];
        [_engine stop];
    }
    @catch(NSException *exception)
    {
        NSLog(@"ForkMic: stop: %@", exception.reason);
    }
    _engine = nil;
    _converter = nil;
}

- (void)stopRecording
{
    if(_watch != nil)
    {
        dispatch_source_cancel(_watch);
        _watch = nil;
    }
    [self stopEngine];
    [self restoreSession];
}

- (void)restoreSession
{
    if(_previousCategory == nil)
    {
        return;
    }
    AVAudioSession *session = AVAudioSession.sharedInstance;
    [session setPreferredInput:nil error:nil];
    [session setActive:NO withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:nil];
    [session setCategory:_previousCategory mode:_previousMode options:_previousOptions error:nil];
    /* NXVolumeButtonMonitor keeps an ambient session active while it watches the volume buttons */
    if([_previousCategory isEqualToString:AVAudioSessionCategoryAmbient])
    {
        [session setActive:YES error:nil];
    }
    _previousCategory = nil;
    _previousMode = nil;
}

/// Lets go of the microphone when the apps that asked for it closed or stopped reading
- (void)watch
{
    if(_watch != nil)
    {
        return;
    }
    _watch = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, _queue);
    dispatch_source_set_timer(_watch, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), 2 * NSEC_PER_SEC, NSEC_PER_SEC / 2);
    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(_watch, ^{
        __strong typeof(weakSelf) me = weakSelf;
        if(me == nil)
        {
            return;
        }
        NSUInteger waiting = 0;
        for(ForkMicClient *client in [me currentClients])
        {
            if([client isWaiting])
            {
                waiting++;
                continue;
            }
            [client end];
            os_unfair_lock_lock(&me->_lock);
            [me->_clients removeObject:client];
            os_unfair_lock_unlock(&me->_lock);
        }
        if(waiting == 0)
        {
            [me stopRecording];
        }
    });
    dispatch_resume(_watch);
}

#pragma mark - Sound (on the engine's thread)

- (void)deliver:(AVAudioPCMBuffer *)buffer converter:(AVAudioConverter *)converter
{
    if(buffer.frameLength == 0)
    {
        return;
    }
    double ratio = kForkMicRate / buffer.format.sampleRate;
    AVAudioFrameCount capacity = (AVAudioFrameCount)((double)buffer.frameLength * ratio) + 256;
    AVAudioPCMBuffer *output = [[AVAudioPCMBuffer alloc] initWithPCMFormat:_outputFormat frameCapacity:capacity];
    if(output == nil)
    {
        return;
    }
    __block BOOL given = NO;
    NSError *error = nil;
    [converter convertToBuffer:output error:&error withInputFromBlock:^AVAudioBuffer *(AVAudioPacketCount count, AVAudioConverterInputStatus *status) {
        if(given)
        {
            *status = AVAudioConverterInputStatus_NoDataNow;
            return nil;
        }
        given = YES;
        *status = AVAudioConverterInputStatus_HaveData;
        return buffer;
    }];
    if(output.frameLength == 0 || output.floatChannelData == NULL)
    {
        return;
    }
    for(ForkMicClient *client in [self currentClients])
    {
        [client appendSamples:output.floatChannelData[0] count:output.frameLength];
    }
}

#pragma mark - Changes

/// Headphones plugged in or out: the engine stopped by itself
- (void)configurationChanged:(NSNotification *)notification
{
    [self restartEngine:notification.object];
}

/// The AirPods connected while an app records
- (void)routeChanged:(NSNotification *)notification
{
    NSNumber *reason = notification.userInfo[AVAudioSessionRouteChangeReasonKey];
    if(reason.unsignedIntegerValue == AVAudioSessionRouteChangeReasonNewDeviceAvailable)
    {
        dispatch_async(_queue, ^{
            [self restartEngine:self->_engine];
        });
    }
}

- (void)restartEngine:(AVAudioEngine *)changed
{
    dispatch_async(_queue, ^{
        if(self->_engine == nil || changed != self->_engine)
        {
            return;
        }
        [self stopEngine];
        NSString *error = [self startRecording];
        if(error != nil)
        {
            /* a Bluetooth route takes a moment to settle */
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), self->_queue, ^{
                if(self->_engine == nil && [self currentClients].count > 0 && [self startRecording] != nil)
                {
                    [self endAll];
                }
            });
        }
    });
}

/// A call or Siri took the microphone
- (void)interrupted:(NSNotification *)notification
{
    NSNumber *type = notification.userInfo[AVAudioSessionInterruptionTypeKey];
    if(type.unsignedIntegerValue != AVAudioSessionInterruptionTypeBegan)
    {
        return;
    }
    dispatch_async(_queue, ^{
        if(self->_engine != nil)
        {
            [self endAll];
        }
    });
}

- (void)endAll
{
    for(ForkMicClient *client in [self currentClients])
    {
        [client end];
    }
    os_unfair_lock_lock(&_lock);
    [_clients removeAllObjects];
    os_unfair_lock_unlock(&_lock);
    [self stopRecording];
}

@end

@implementation ForkMicClient {
    os_unfair_lock _lock;
    NSMutableData *_samples;
    BOOL _running;
    CFTimeInterval _lastRead;
}

- (instancetype)init
{
    self = [super init];
    if(self)
    {
        _lock = OS_UNFAIR_LOCK_INIT;
        _samples = [NSMutableData data];
    }
    return self;
}

- (void)startWithReply:(void (^)(NSString *, double))reply
{
    os_unfair_lock_lock(&_lock);
    [_samples setLength:0];
    _running = YES;
    _lastRead = CACurrentMediaTime();
    os_unfair_lock_unlock(&_lock);
    [ForkMicRecorder.shared addClient:self reply:^(NSString *error) {
        if(error != nil)
        {
            [self end];
        }
        else
        {
            /* the permission question may have taken a while */
            os_unfair_lock_lock(&self->_lock);
            self->_lastRead = CACurrentMediaTime();
            os_unfair_lock_unlock(&self->_lock);
        }
        reply(error, kForkMicRate);
    }];
}

- (void)readWithReply:(void (^)(NSData *, BOOL))reply
{
    os_unfair_lock_lock(&_lock);
    NSData *ready = _samples;
    _samples = [NSMutableData data];
    BOOL running = _running;
    _lastRead = CACurrentMediaTime();
    os_unfair_lock_unlock(&_lock);
    reply(ready, running);
}

- (void)stop
{
    [self end];
    [ForkMicRecorder.shared removeClient:self];
}

- (void)end
{
    os_unfair_lock_lock(&_lock);
    _running = NO;
    os_unfair_lock_unlock(&_lock);
}

- (BOOL)isWaiting
{
    os_unfair_lock_lock(&_lock);
    BOOL waiting = _running && (CACurrentMediaTime() - _lastRead) < kForkMicIdle;
    os_unfair_lock_unlock(&_lock);
    return waiting;
}

- (void)appendSamples:(const float *)samples count:(NSUInteger)count
{
    os_unfair_lock_lock(&_lock);
    if(_running && _samples.length < kForkMicMaxBytes)
    {
        [_samples appendBytes:samples length:count * sizeof(float)];
    }
    os_unfair_lock_unlock(&_lock);
}

@end
