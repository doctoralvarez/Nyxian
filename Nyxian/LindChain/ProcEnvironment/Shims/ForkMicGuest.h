/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-12-20): the stream and ForkHook, for ForkCamGuest too.
  - 1.0.0 (2026-12-20): the microphone inside Nyxian, on the app's side.
*/

#ifndef PROCENVIRONMENT_FORKMICGUEST_H
#define PROCENVIRONMENT_FORKMICGUEST_H

#import <Foundation/Foundation.h>
#import <objc/runtime.h>

typedef void (^ForkMicConsumer)(const float *samples, NSUInteger count);

/// One stream per process, shared by whoever records in it. Consumers run on its queue.
@interface ForkMicStream : NSObject

@property (nonatomic, readonly) double sampleRate;

+ (instancetype)shared;
/// nil: iOS refused and so did Nyxian (it is written to the app's console)
- (NSUUID *)addConsumer:(ForkMicConsumer)consumer ended:(dispatch_block_t)ended;
/// After it returns the consumer is not called again (unless it is the caller)
- (void)removeConsumer:(NSUUID *)token;

@end

/// Replaces a method of cls (never the superclass's) and gives the one it had
BOOL ForkHook(Class cls, SEL selector, IMP replacement, IMP *original);

/// When iOS refuses to record in this process, AVAudioRecorder and the taps on
/// AVAudioEngine's input node get their sound from Nyxian (ForkMicHost).
void ForkMicGuestInit(void);

#endif /* PROCENVIRONMENT_FORKMICGUEST_H */
