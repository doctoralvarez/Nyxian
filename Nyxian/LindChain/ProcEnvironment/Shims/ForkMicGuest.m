/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-12-20): Bluetooth (AirPods): an app that records in the
    playAndRecord or record category also gets the Bluetooth options, so its
    sound and its microphone go to the AirPods when they are connected. The
    stream is shared with ForkCamGuest.
  - 1.0.0 (2026-12-20): the app's own call to iOS always goes first; only when
    iOS refuses is the sound asked from Nyxian. Covers AVAudioRecorder (any
    format it can write) and AVAudioEngine with a tap on its input node. AVCaptureSession
    is in ForkCamGuest. Not covered: AudioQueue, audio units used directly, and
    an engine that sends the microphone on to other nodes.
*/

#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#import <mach/mach_time.h>
#import <math.h>
#import <LindChain/ProcEnvironment/Shims/ForkMicGuest.h>
#import <LindChain/ProcEnvironment/Shims/proxy.h>

#if !HOST_ENV

static const char kForkRecorderKey;
static const char kForkEngineKey;

#pragma mark - The sound from Nyxian

@implementation ForkMicStream {
    dispatch_queue_t _queue;
    NSMutableDictionary<NSUUID *, ForkMicConsumer> *_consumers;
    NSMutableDictionary<NSUUID *, dispatch_block_t> *_ended;
    BOOL _running;
    NSUInteger _generation;
}

static const char kForkStreamQueueKey;

+ (instancetype)shared
{
    static ForkMicStream *shared = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        shared = [[ForkMicStream alloc] init];
    });
    return shared;
}

- (instancetype)init
{
    self = [super init];
    if(self)
    {
        _queue = dispatch_queue_create("com.doctoralvarez.nyxian.guest-microphone", DISPATCH_QUEUE_SERIAL);
        dispatch_queue_set_specific(_queue, &kForkStreamQueueKey, (void *)&kForkStreamQueueKey, NULL);
        _consumers = [NSMutableDictionary dictionary];
        _ended = [NSMutableDictionary dictionary];
        _sampleRate = 48000;
    }
    return self;
}

- (void)onQueue:(dispatch_block_t)work
{
    if(dispatch_get_specific(&kForkStreamQueueKey) != NULL)
    {
        work();
    }
    else
    {
        dispatch_sync(_queue, work);
    }
}

- (NSUUID *)addConsumer:(ForkMicConsumer)consumer ended:(dispatch_block_t)ended
{
    if(hostProcessProxy == nil)
    {
        return nil;
    }
    __block NSUUID *token = nil;
    [self onQueue:^{
        if(!self->_running && ![self start])
        {
            return;
        }
        token = [NSUUID UUID];
        self->_consumers[token] = consumer;
        self->_ended[token] = ended;
    }];
    return token;
}

- (void)removeConsumer:(NSUUID *)token
{
    if(token == nil)
    {
        return;
    }
    [self onQueue:^{
        [self->_consumers removeObjectForKey:token];
        [self->_ended removeObjectForKey:token];
        if(self->_consumers.count == 0 && self->_running)
        {
            self->_running = NO;
            self->_generation++;
            [hostProcessProxy forkMicStop];
        }
    }];
}

/// On the queue. The reply comes on the XPC connection's own queue.
- (BOOL)start
{
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block NSString *problem = @"Nyxian did not answer.";
    __block double rate = 0;
    [hostProcessProxy forkMicStartWithReply:^(NSString *error, double sampleRate) {
        problem = error;
        rate = sampleRate;
        dispatch_semaphore_signal(done);
    }];
    if(dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC)) != 0)
    {
        fprintf(stderr, "[Nyxian] microphone: Nyxian did not answer\n");
        [hostProcessProxy forkMicStop];
        return NO;
    }
    if(problem != nil || rate <= 0)
    {
        fprintf(stderr, "[Nyxian] microphone: %s\n", problem.UTF8String ?: "no sample rate");
        return NO;
    }
    fprintf(stderr, "[Nyxian] microphone: iOS does not let this process record; Nyxian records for it\n");
    _sampleRate = rate;
    _running = YES;
    _generation++;
    [self readAfter:0.02 generation:_generation];
    return YES;
}

- (void)readAfter:(double)seconds generation:(NSUInteger)generation
{
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), _queue, ^{
        if(!self->_running || self->_generation != generation)
        {
            return;
        }
        [hostProcessProxy forkMicReadWithReply:^(NSData *samples, BOOL running) {
            dispatch_async(self->_queue, ^{
                [self received:samples running:running generation:generation];
            });
        }];
    });
}

- (void)received:(NSData *)samples running:(BOOL)running generation:(NSUInteger)generation
{
    if(!_running || _generation != generation)
    {
        return;
    }
    NSUInteger count = samples.length / sizeof(float);
    if(count > 0)
    {
        for(ForkMicConsumer consumer in _consumers.allValues)
        {
            consumer((const float *)samples.bytes, count);
        }
    }
    if(!_running || _generation != generation)
    {
        return;
    }
    if(!running)
    {
        NSArray<dispatch_block_t> *ended = _ended.allValues;
        _running = NO;
        _generation++;
        [_consumers removeAllObjects];
        [_ended removeAllObjects];
        for(dispatch_block_t block in ended)
        {
            block();
        }
        return;
    }
    [self readAfter:0.03 generation:generation];
}

@end

#pragma mark - Conversion

/// Mono float samples at the stream's rate into any PCM format
@interface ForkMicConverter : NSObject

- (instancetype)initWithRate:(double)rate format:(AVAudioFormat *)format;
- (void)convert:(const float *)samples count:(NSUInteger)count chunk:(AVAudioFrameCount)chunk handler:(void (^)(AVAudioPCMBuffer *buffer))handler;

@end

@implementation ForkMicConverter {
    AVAudioFormat *_input;
    AVAudioFormat *_output;
    AVAudioConverter *_converter;
}

- (instancetype)initWithRate:(double)rate format:(AVAudioFormat *)format
{
    self = [super init];
    if(self)
    {
        _output = format;
        _input = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32 sampleRate:rate channels:1 interleaved:NO];
        _converter = [[AVAudioConverter alloc] initFromFormat:_input toFormat:format];
        if(_converter == nil)
        {
            return nil;
        }
        if(format.channelCount > 1)
        {
            /* the one channel on every channel */
            NSMutableArray<NSNumber *> *map = [NSMutableArray array];
            for(AVAudioChannelCount i = 0; i < format.channelCount; i++)
            {
                [map addObject:@0];
            }
            _converter.channelMap = map;
        }
    }
    return self;
}

- (void)convert:(const float *)samples count:(NSUInteger)count chunk:(AVAudioFrameCount)chunk handler:(void (^)(AVAudioPCMBuffer *))handler
{
    AVAudioPCMBuffer *source = [[AVAudioPCMBuffer alloc] initWithPCMFormat:_input frameCapacity:(AVAudioFrameCount)count];
    if(source == nil || source.floatChannelData == NULL)
    {
        return;
    }
    memcpy(source.floatChannelData[0], samples, count * sizeof(float));
    source.frameLength = (AVAudioFrameCount)count;
    
    __block BOOL given = NO;
    AVAudioConverterInputBlock feed = ^AVAudioBuffer *(AVAudioPacketCount packets, AVAudioConverterInputStatus *status) {
        if(given)
        {
            *status = AVAudioConverterInputStatus_NoDataNow;
            return nil;
        }
        given = YES;
        *status = AVAudioConverterInputStatus_HaveData;
        return source;
    };
    for(;;)
    {
        AVAudioPCMBuffer *result = [[AVAudioPCMBuffer alloc] initWithPCMFormat:_output frameCapacity:chunk];
        if(result == nil)
        {
            return;
        }
        NSError *error = nil;
        AVAudioConverterOutputStatus status = [_converter convertToBuffer:result error:&error withInputFromBlock:feed];
        AVAudioFrameCount got = result.frameLength;
        if(got > 0)
        {
            handler(result);
        }
        if(status != AVAudioConverterOutputStatus_HaveData || got < chunk)
        {
            return;
        }
    }
}

@end

#pragma mark - AVAudioRecorder

@interface ForkRecorderState : NSObject {
@public
    NSUUID *token;
    AVAudioFile *file;
    ForkMicConverter *converter;
    BOOL paused;
    double written;     /* seconds */
    double limit;       /* seconds, 0: none */
    float averagePower;
    float peakPower;
}
@end

@implementation ForkRecorderState

- (void)dealloc
{
    /* the consumer holds nothing of the recorder; asynchronous, this may be any thread */
    NSUUID *mine = token;
    if(mine != nil)
    {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            [ForkMicStream.shared removeConsumer:mine];
        });
    }
}

@end

static BOOL (*orig_record)(AVAudioRecorder *, SEL);
static BOOL (*orig_recordForDuration)(AVAudioRecorder *, SEL, NSTimeInterval);
static BOOL (*orig_recordAtTime)(AVAudioRecorder *, SEL, NSTimeInterval);
static BOOL (*orig_recordAtTimeForDuration)(AVAudioRecorder *, SEL, NSTimeInterval, NSTimeInterval);
static void (*orig_recorderPause)(AVAudioRecorder *, SEL);
static void (*orig_recorderStop)(AVAudioRecorder *, SEL);
static BOOL (*orig_recorderIsRecording)(AVAudioRecorder *, SEL);
static NSTimeInterval (*orig_recorderCurrentTime)(AVAudioRecorder *, SEL);
static void (*orig_recorderUpdateMeters)(AVAudioRecorder *, SEL);
static float (*orig_recorderAverage)(AVAudioRecorder *, SEL, NSUInteger);
static float (*orig_recorderPeak)(AVAudioRecorder *, SEL, NSUInteger);

static ForkRecorderState *ForkRecorderGet(AVAudioRecorder *recorder)
{
    return objc_getAssociatedObject(recorder, &kForkRecorderKey);
}

/// Closes the file and tells the delegate, as AVAudioRecorder does
static void ForkRecorderFinish(AVAudioRecorder *recorder, ForkRecorderState *state)
{
    NSUUID *token = nil;
    @synchronized(state)
    {
        token = state->token;
        state->token = nil;
    }
    [ForkMicStream.shared removeConsumer:token];
    @synchronized(state)
    {
        state->file = nil;
    }
    if(ForkRecorderGet(recorder) != state)
    {
        return;
    }
    objc_setAssociatedObject(recorder, &kForkRecorderKey, nil, OBJC_ASSOCIATION_RETAIN);
    dispatch_async(dispatch_get_main_queue(), ^{
        id<AVAudioRecorderDelegate> delegate = recorder.delegate;
        if([delegate respondsToSelector:@selector(audioRecorderDidFinishRecording:successfully:)])
        {
            [delegate audioRecorderDidFinishRecording:recorder successfully:YES];
        }
    });
}

static BOOL ForkRecorderStart(AVAudioRecorder *recorder, NSTimeInterval limit)
{
    if(hostProcessProxy == nil || recorder.url == nil)
    {
        return NO;
    }
    
    /* the refused recorder still has the file open: it must not write its header over ours later */
    id<AVAudioRecorderDelegate> delegate = recorder.delegate;
    recorder.delegate = nil;
    orig_recorderStop(recorder, @selector(stop));
    recorder.delegate = delegate;
    
    NSDictionary<NSString *, id> *settings = recorder.settings;
    if(settings.count == 0)
    {
        settings = recorder.format.settings;
    }
    NSError *error = nil;
    AVAudioFile *file = [[AVAudioFile alloc] initForWriting:recorder.url settings:settings ?: @{} error:&error];
    if(file == nil)
    {
        fprintf(stderr, "[Nyxian] microphone: cannot write the recording: %s\n", error.localizedDescription.UTF8String ?: "?");
        return NO;
    }
    
    ForkRecorderState *state = [[ForkRecorderState alloc] init];
    state->file = file;
    state->limit = limit;
    state->averagePower = -160;
    state->peakPower = -160;
    
    __weak ForkRecorderState *weakState = state;
    __weak AVAudioRecorder *weakRecorder = recorder;
    dispatch_block_t finish = ^{
        AVAudioRecorder *strongRecorder = weakRecorder;
        ForkRecorderState *strongState = weakState;
        if(strongRecorder != nil && strongState != nil)
        {
            ForkRecorderFinish(strongRecorder, strongState);
        }
    };
    NSUUID *token = [ForkMicStream.shared addConsumer:^(const float *samples, NSUInteger count) {
        ForkRecorderState *now = weakState;
        if(now == nil)
        {
            return;
        }
        BOOL reached = NO;
        @synchronized(now)
        {
            if(now->paused || now->file == nil)
            {
                return;
            }
            double rate = ForkMicStream.shared.sampleRate;
            if(now->converter == nil)
            {
                now->converter = [[ForkMicConverter alloc] initWithRate:rate format:now->file.processingFormat];
            }
            if(now->limit > 0)
            {
                double left = now->limit - now->written;
                NSUInteger allowed = left > 0 ? (NSUInteger)(left * rate) : 0;
                if(allowed <= count)
                {
                    count = allowed;
                    reached = YES;
                }
            }
            if(count > 0)
            {
                float sum = 0, peak = 0;
                for(NSUInteger i = 0; i < count; i++)
                {
                    float value = fabsf(samples[i]);
                    sum += value * value;
                    peak = value > peak ? value : peak;
                }
                float rms = sqrtf(sum / (float)count);
                now->averagePower = rms > 0 ? fmaxf(-160, 20 * log10f(rms)) : -160;
                now->peakPower = peak > 0 ? fmaxf(-160, 20 * log10f(peak)) : -160;
                AVAudioFile *output = now->file;
                [now->converter convert:samples count:count chunk:4096 handler:^(AVAudioPCMBuffer *buffer) {
                    [output writeFromBuffer:buffer error:nil];
                }];
                now->written += (double)count / rate;
            }
        }
        if(reached)
        {
            finish();
        }
    } ended:finish];
    if(token == nil)
    {
        return NO;
    }
    @synchronized(state)
    {
        state->token = token;
    }
    objc_setAssociatedObject(recorder, &kForkRecorderKey, state, OBJC_ASSOCIATION_RETAIN);
    return YES;
}

/// YES: a recording from Nyxian was paused and goes on, or is already going
static BOOL ForkRecorderResume(AVAudioRecorder *recorder)
{
    ForkRecorderState *state = ForkRecorderGet(recorder);
    if(state == nil)
    {
        return NO;
    }
    @synchronized(state)
    {
        state->paused = NO;
    }
    return YES;
}

static BOOL hook_record(AVAudioRecorder *self, SEL _cmd)
{
    return ForkRecorderResume(self) || orig_record(self, _cmd) || ForkRecorderStart(self, 0);
}

static BOOL hook_recordForDuration(AVAudioRecorder *self, SEL _cmd, NSTimeInterval duration)
{
    return ForkRecorderResume(self) || orig_recordForDuration(self, _cmd, duration) || ForkRecorderStart(self, duration);
}

static BOOL hook_recordAtTime(AVAudioRecorder *self, SEL _cmd, NSTimeInterval time)
{
    return ForkRecorderResume(self) || orig_recordAtTime(self, _cmd, time) || ForkRecorderStart(self, 0);
}

static BOOL hook_recordAtTimeForDuration(AVAudioRecorder *self, SEL _cmd, NSTimeInterval time, NSTimeInterval duration)
{
    return ForkRecorderResume(self) || orig_recordAtTimeForDuration(self, _cmd, time, duration) || ForkRecorderStart(self, duration);
}

static void hook_recorderPause(AVAudioRecorder *self, SEL _cmd)
{
    ForkRecorderState *state = ForkRecorderGet(self);
    if(state == nil)
    {
        orig_recorderPause(self, _cmd);
        return;
    }
    @synchronized(state)
    {
        state->paused = YES;
    }
}

static void hook_recorderStop(AVAudioRecorder *self, SEL _cmd)
{
    ForkRecorderState *state = ForkRecorderGet(self);
    if(state == nil)
    {
        orig_recorderStop(self, _cmd);
        return;
    }
    ForkRecorderFinish(self, state);
}

static BOOL hook_recorderIsRecording(AVAudioRecorder *self, SEL _cmd)
{
    ForkRecorderState *state = ForkRecorderGet(self);
    return state != nil ? !state->paused : orig_recorderIsRecording(self, _cmd);
}

static NSTimeInterval hook_recorderCurrentTime(AVAudioRecorder *self, SEL _cmd)
{
    ForkRecorderState *state = ForkRecorderGet(self);
    return state != nil ? state->written : orig_recorderCurrentTime(self, _cmd);
}

static void hook_recorderUpdateMeters(AVAudioRecorder *self, SEL _cmd)
{
    if(ForkRecorderGet(self) == nil)
    {
        orig_recorderUpdateMeters(self, _cmd);
    }
}

static float hook_recorderAverage(AVAudioRecorder *self, SEL _cmd, NSUInteger channel)
{
    ForkRecorderState *state = ForkRecorderGet(self);
    return state != nil ? state->averagePower : orig_recorderAverage(self, _cmd, channel);
}

static float hook_recorderPeak(AVAudioRecorder *self, SEL _cmd, NSUInteger channel)
{
    ForkRecorderState *state = ForkRecorderGet(self);
    return state != nil ? state->peakPower : orig_recorderPeak(self, _cmd, channel);
}

#pragma mark - AVAudioEngine

@interface ForkEngineState : NSObject {
@public
    AVAudioNodeTapBlock tap;
    AVAudioFormat *format;
    AVAudioFrameCount chunk;
    BOOL usesInput;
    /* while Nyxian records for this engine */
    NSUUID *token;
    ForkMicConverter *converter;
    NSMutableData *pending;
    AVAudioFramePosition position;
}
@end

@implementation ForkEngineState

- (void)dealloc
{
    NSUUID *mine = token;
    if(mine != nil)
    {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            [ForkMicStream.shared removeConsumer:mine];
        });
    }
}

@end

static AVAudioInputNode *(*orig_engineInputNode)(AVAudioEngine *, SEL);
static BOOL (*orig_engineStart)(AVAudioEngine *, SEL, NSError **);
static void (*orig_engineStop)(AVAudioEngine *, SEL);
static void (*orig_enginePause)(AVAudioEngine *, SEL);
static BOOL (*orig_engineIsRunning)(AVAudioEngine *, SEL);
static void (*orig_installTap)(AVAudioNode *, SEL, AVAudioNodeBus, AVAudioFrameCount, AVAudioFormat *, AVAudioNodeTapBlock);
static void (*orig_removeTap)(AVAudioNode *, SEL, AVAudioNodeBus);

static ForkEngineState *ForkEngineGet(AVAudioEngine *engine, BOOL create)
{
    if(engine == nil)
    {
        return nil;
    }
    @synchronized(engine)
    {
        ForkEngineState *state = objc_getAssociatedObject(engine, &kForkEngineKey);
        if(state == nil && create)
        {
            state = [[ForkEngineState alloc] init];
            objc_setAssociatedObject(engine, &kForkEngineKey, state, OBJC_ASSOCIATION_RETAIN);
        }
        return state;
    }
}

static BOOL ForkEngineBegin(AVAudioEngine *engine, ForkEngineState *state)
{
    __weak ForkEngineState *weakState = state;
    NSMutableData *pending = [NSMutableData data];
    @synchronized(state)
    {
        state->pending = pending;
        state->converter = nil;
        state->position = 0;
    }
    NSUUID *token = [ForkMicStream.shared addConsumer:^(const float *samples, NSUInteger count) {
        ForkEngineState *now = weakState;
        if(now == nil)
        {
            return;
        }
        AVAudioNodeTapBlock tap = nil;
        NSData *ready = nil;
        ForkMicConverter *converter = nil;
        AVAudioFormat *format = nil;
        AVAudioFrameCount chunk = 0;
        double rate = ForkMicStream.shared.sampleRate;
        @synchronized(now)
        {
            if(now->tap == nil || now->format == nil)
            {
                return;
            }
            [now->pending appendBytes:samples length:count * sizeof(float)];
            /* about one buffer of the size the app asked for */
            double wanted = (double)now->chunk * rate / now->format.sampleRate;
            if((double)(now->pending.length / sizeof(float)) < wanted)
            {
                return;
            }
            if(now->converter == nil)
            {
                now->converter = [[ForkMicConverter alloc] initWithRate:rate format:now->format];
            }
            tap = now->tap;
            format = now->format;
            chunk = now->chunk;
            converter = now->converter;
            ready = now->pending;
            now->pending = [NSMutableData data];
        }
        /* the app's block runs without the lock: it may remove its tap or stop the engine */
        [converter convert:(const float *)ready.bytes count:ready.length / sizeof(float) chunk:chunk handler:^(AVAudioPCMBuffer *buffer) {
            AVAudioFramePosition position = 0;
            @synchronized(now)
            {
                if(now->tap != tap)
                {
                    return;
                }
                position = now->position;
                now->position += buffer.frameLength;
            }
            AVAudioTime *when = [AVAudioTime timeWithHostTime:mach_absolute_time() sampleTime:position atRate:format.sampleRate];
            tap(buffer, when);
        }];
    } ended:^{
        ForkEngineState *now = weakState;
        if(now != nil)
        {
            @synchronized(now)
            {
                now->token = nil;
            }
        }
    }];
    @synchronized(state)
    {
        state->token = token;
    }
    return token != nil;
}

static void ForkEngineEnd(ForkEngineState *state)
{
    if(state == nil)
    {
        return;
    }
    NSUUID *token = nil;
    @synchronized(state)
    {
        token = state->token;
        state->token = nil;
    }
    [ForkMicStream.shared removeConsumer:token];
}

static BOOL ForkEngineRuns(AVAudioEngine *engine)
{
    ForkEngineState *state = ForkEngineGet(engine, NO);
    if(state == nil)
    {
        return NO;
    }
    @synchronized(state)
    {
        return state->token != nil;
    }
}

static AVAudioInputNode *hook_engineInputNode(AVAudioEngine *self, SEL _cmd)
{
    AVAudioInputNode *node = orig_engineInputNode(self, _cmd);
    ForkEngineState *state = ForkEngineGet(self, YES);
    state->usesInput = YES;
    return node;
}

static BOOL hook_engineStart(AVAudioEngine *self, SEL _cmd, NSError **error)
{
    if(ForkEngineRuns(self))
    {
        return YES;
    }
    NSError *problem = nil;
    if(orig_engineStart(self, _cmd, &problem))
    {
        return YES;
    }
    ForkEngineState *state = ForkEngineGet(self, NO);
    if(state != nil && state->usesInput && ForkEngineBegin(self, state))
    {
        return YES;
    }
    if(error != NULL)
    {
        *error = problem;
    }
    return NO;
}

static void hook_engineStop(AVAudioEngine *self, SEL _cmd)
{
    ForkEngineEnd(ForkEngineGet(self, NO));
    orig_engineStop(self, _cmd);
}

static void hook_enginePause(AVAudioEngine *self, SEL _cmd)
{
    ForkEngineEnd(ForkEngineGet(self, NO));
    orig_enginePause(self, _cmd);
}

static BOOL hook_engineIsRunning(AVAudioEngine *self, SEL _cmd)
{
    return ForkEngineRuns(self) || orig_engineIsRunning(self, _cmd);
}

static void hook_installTap(AVAudioNode *self, SEL _cmd, AVAudioNodeBus bus, AVAudioFrameCount size, AVAudioFormat *format, AVAudioNodeTapBlock block)
{
    orig_installTap(self, _cmd, bus, size, format, block);
    if(bus != 0 || ![self isKindOfClass:AVAudioInputNode.class])
    {
        return;
    }
    ForkEngineState *state = ForkEngineGet(self.engine, YES);
    if(state == nil)
    {
        return;
    }
    AVAudioFormat *used = format ?: [self outputFormatForBus:0];
    if(used == nil || used.sampleRate <= 0 || used.channelCount == 0)
    {
        used = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:48000 channels:1];
    }
    @synchronized(state)
    {
        state->usesInput = YES;
        state->tap = [block copy];
        state->format = used;
        state->converter = nil;
        /* AVAudioEngine also keeps it within reason, whatever the app asks for */
        state->chunk = size < 512 ? 512 : (size > 19200 ? 19200 : size);
    }
}

static void hook_removeTap(AVAudioNode *self, SEL _cmd, AVAudioNodeBus bus)
{
    orig_removeTap(self, _cmd, bus);
    if(bus != 0 || ![self isKindOfClass:AVAudioInputNode.class])
    {
        return;
    }
    ForkEngineState *state = ForkEngineGet(self.engine, NO);
    if(state != nil)
    {
        @synchronized(state)
        {
            state->tap = nil;
        }
    }
}

#pragma mark - AVAudioSession (Bluetooth)

static BOOL (*orig_category)(AVAudioSession *, SEL, AVAudioSessionCategory, NSError **);
static BOOL (*orig_categoryOptions)(AVAudioSession *, SEL, AVAudioSessionCategory, AVAudioSessionCategoryOptions, NSError **);
static BOOL (*orig_categoryMode)(AVAudioSession *, SEL, AVAudioSessionCategory, AVAudioSessionMode, AVAudioSessionCategoryOptions, NSError **);
static BOOL (*orig_categoryPolicy)(AVAudioSession *, SEL, AVAudioSessionCategory, AVAudioSessionMode, AVAudioSessionRouteSharingPolicy, AVAudioSessionCategoryOptions, NSError **);

/// Without these options iOS leaves the AirPods out while an app may record
static AVAudioSessionCategoryOptions ForkBluetooth(AVAudioSessionCategory category)
{
    const AVAudioSessionCategoryOptions handsFree = (AVAudioSessionCategoryOptions)0x4; /* AllowBluetoothHFP */
    if([category isEqualToString:AVAudioSessionCategoryPlayAndRecord])
    {
        return handsFree | AVAudioSessionCategoryOptionAllowBluetoothA2DP;
    }
    if([category isEqualToString:AVAudioSessionCategoryRecord])
    {
        return handsFree;
    }
    return 0;
}

static BOOL hook_category(AVAudioSession *self, SEL _cmd, AVAudioSessionCategory category, NSError **error)
{
    AVAudioSessionCategoryOptions extra = ForkBluetooth(category);
    if(extra != 0 && orig_categoryOptions(self, @selector(setCategory:withOptions:error:), category, extra, NULL))
    {
        return YES;
    }
    return orig_category(self, _cmd, category, error);
}

static BOOL hook_categoryOptions(AVAudioSession *self, SEL _cmd, AVAudioSessionCategory category, AVAudioSessionCategoryOptions options, NSError **error)
{
    AVAudioSessionCategoryOptions extra = ForkBluetooth(category);
    if((options | extra) != options && orig_categoryOptions(self, _cmd, category, options | extra, NULL))
    {
        return YES;
    }
    return orig_categoryOptions(self, _cmd, category, options, error);
}

static BOOL hook_categoryMode(AVAudioSession *self, SEL _cmd, AVAudioSessionCategory category, AVAudioSessionMode mode, AVAudioSessionCategoryOptions options, NSError **error)
{
    AVAudioSessionCategoryOptions extra = ForkBluetooth(category);
    if((options | extra) != options && orig_categoryMode(self, _cmd, category, mode, options | extra, NULL))
    {
        return YES;
    }
    return orig_categoryMode(self, _cmd, category, mode, options, error);
}

static BOOL hook_categoryPolicy(AVAudioSession *self, SEL _cmd, AVAudioSessionCategory category, AVAudioSessionMode mode, AVAudioSessionRouteSharingPolicy policy, AVAudioSessionCategoryOptions options, NSError **error)
{
    AVAudioSessionCategoryOptions extra = ForkBluetooth(category);
    if((options | extra) != options && orig_categoryPolicy(self, _cmd, category, mode, policy, options | extra, NULL))
    {
        return YES;
    }
    return orig_categoryPolicy(self, _cmd, category, mode, policy, options, error);
}

#pragma mark - Hooks

BOOL ForkHook(Class cls, SEL selector, IMP replacement, IMP *original)
{
    Method method = class_getInstanceMethod(cls, selector);
    if(method == NULL)
    {
        return NO;
    }
    *original = method_getImplementation(method);
    /* a method inherited from a superclass is added to cls, the superclass stays as it is */
    if(!class_addMethod(cls, selector, replacement, method_getTypeEncoding(method)))
    {
        method_setImplementation(method, replacement);
    }
    return YES;
}

#define FORK_HOOK(cls, sel, name) ForkHook(cls, sel, (IMP)hook_##name, (IMP *)&orig_##name)

void ForkMicGuestInit(void)
{
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class recorder = AVAudioRecorder.class;
        /* the getters first: once record is replaced all of them must be */
        BOOL ready = FORK_HOOK(recorder, @selector(isRecording), recorderIsRecording)
                  && FORK_HOOK(recorder, @selector(currentTime), recorderCurrentTime)
                  && FORK_HOOK(recorder, @selector(updateMeters), recorderUpdateMeters)
                  && FORK_HOOK(recorder, @selector(averagePowerForChannel:), recorderAverage)
                  && FORK_HOOK(recorder, @selector(peakPowerForChannel:), recorderPeak)
                  && FORK_HOOK(recorder, @selector(pause), recorderPause)
                  && FORK_HOOK(recorder, @selector(stop), recorderStop);
        if(ready)
        {
            FORK_HOOK(recorder, @selector(record), record);
            FORK_HOOK(recorder, @selector(recordForDuration:), recordForDuration);
            FORK_HOOK(recorder, @selector(recordAtTime:), recordAtTime);
            FORK_HOOK(recorder, @selector(recordAtTime:forDuration:), recordAtTimeForDuration);
        }
        
        /* the plain one uses the one with options: that one first */
        Class session = AVAudioSession.class;
        if(FORK_HOOK(session, @selector(setCategory:withOptions:error:), categoryOptions))
        {
            FORK_HOOK(session, @selector(setCategory:error:), category);
        }
        FORK_HOOK(session, @selector(setCategory:mode:options:error:), categoryMode);
        FORK_HOOK(session, @selector(setCategory:mode:routeSharingPolicy:options:error:), categoryPolicy);
        
        Class engine = AVAudioEngine.class;
        ready = FORK_HOOK(engine, @selector(isRunning), engineIsRunning)
             && FORK_HOOK(engine, @selector(stop), engineStop)
             && FORK_HOOK(engine, @selector(pause), enginePause)
             && FORK_HOOK(engine, @selector(inputNode), engineInputNode)
             && FORK_HOOK(AVAudioInputNode.class, @selector(installTapOnBus:bufferSize:format:block:), installTap)
             && FORK_HOOK(AVAudioInputNode.class, @selector(removeTapOnBus:), removeTap);
        if(ready)
        {
            FORK_HOOK(engine, @selector(startAndReturnError:), engineStart);
        }
    });
}

#endif /* !HOST_ENV */
