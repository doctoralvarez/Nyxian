/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-12-20): the microphone for the apps that run inside Nyxian.
    iOS does not let the extension process that runs them record (record
    returns NO, AVAudioEngine fails with 'what'), but it does let Nyxian:
    Nyxian records and each app asks for the sound over its XPC connection.
*/

#ifndef PROCENVIRONMENT_SERVER_FORKMICHOST_H
#define PROCENVIRONMENT_SERVER_FORKMICHOST_H

#import <Foundation/Foundation.h>

/// The sound of one guest process. Released with its ServerSession.
@interface ForkMicClient : NSObject

/// error is nil when Nyxian is recording. sampleRate: mono 32-bit float samples per second.
- (void)startWithReply:(void (^)(NSString *error, double sampleRate))reply;
/// What was recorded since the last read. running is NO when the recording ended (a call, for example).
- (void)readWithReply:(void (^)(NSData *samples, BOOL running))reply;
- (void)stop;

@end

#endif /* PROCENVIRONMENT_SERVER_FORKMICHOST_H */
