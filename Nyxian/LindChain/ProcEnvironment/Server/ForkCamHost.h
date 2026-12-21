/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-12-20): the camera for the apps that run inside Nyxian, like
    ForkMicHost: Nyxian captures and hands each frame (an IOSurface, nothing
    is copied) to the app that asked.
*/

#ifndef PROCENVIRONMENT_SERVER_FORKCAMHOST_H
#define PROCENVIRONMENT_SERVER_FORKCAMHOST_H

#import <Foundation/Foundation.h>
#import <IOSurface/IOSurfaceObjC.h>

/// The camera of one guest process. Released with its ServerSession.
@interface ForkCamClient : NSObject

/// position: AVCaptureDevicePosition. angle: rotation of the frames in degrees. Again to change any of them.
- (void)startWithPosition:(NSInteger)position preset:(NSString *)preset format:(uint32_t)format angle:(double)angle reply:(void (^)(NSString *error))reply;
/// Answers with the next frame, or without one after a second. running is NO when the camera ended.
- (void)readWithReply:(void (^)(IOSurface *surface, int64_t value, int32_t timescale, BOOL running))reply;
- (void)stop;

@end

#endif /* PROCENVIRONMENT_SERVER_FORKCAMHOST_H */
