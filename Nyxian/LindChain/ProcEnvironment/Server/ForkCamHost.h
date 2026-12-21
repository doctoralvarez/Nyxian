/*
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-12-20): the lens the app asks for, photos, codes (QR, bar
    codes), zoom, focus, exposure and torch.
  - 1.0.0 (2026-12-20): the camera for the apps that run inside Nyxian, like
    ForkMicHost: Nyxian captures and hands each frame (an IOSurface, nothing
    is copied) to the app that asked.
*/

#ifndef PROCENVIRONMENT_SERVER_FORKCAMHOST_H
#define PROCENVIRONMENT_SERVER_FORKCAMHOST_H

#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <IOSurface/IOSurfaceObjC.h>

/// The camera of one guest process. Released with its ServerSession.
@interface ForkCamClient : NSObject

/// position: AVCaptureDevicePosition. lens: AVCaptureDeviceType. codes: the types to read, with commas. angle: rotation of the frames in degrees. Again to change any of them.
- (void)startWithPosition:(NSInteger)position lens:(NSString *)lens preset:(NSString *)preset format:(uint32_t)format angle:(double)angle codes:(NSString *)codes reply:(void (^)(NSString *error))reply;
/// Answers with the next frame, or without one after a second. running is NO when the camera ended.
- (void)readWithReply:(void (^)(IOSurface *surface, NSData *codes, int64_t value, int32_t timescale, BOOL running))reply;
- (void)control:(NSString *)name value:(double)value point:(CGPoint)point;
- (void)photoWithFlash:(NSInteger)flash jpeg:(BOOL)jpeg angle:(double)angle reply:(void (^)(NSData *data, NSString *error))reply;
- (void)stop;

@end

#endif /* PROCENVIRONMENT_SERVER_FORKCAMHOST_H */
