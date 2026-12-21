/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-12-20): photos, codes and the camera's controls for ForkCamGuest.
*/

#ifndef PROCENVIRONMENT_FORKCAMPARTS_H
#define PROCENVIRONMENT_FORKCAMPARTS_H

#import <AVFoundation/AVFoundation.h>

/// The AVCapturePhoto and settings an app gets for a photo Nyxian took (data: JPEG or HEIC)
AVCapturePhoto *ForkPhotoMake(NSData *data, AVCapturePhotoSettings *settings, CMTime time);
AVCaptureResolvedPhotoSettings *ForkPhotoSettingsMake(AVCapturePhotoSettings *settings, CMVideoDimensions size);

/// The code objects for an app, from what Nyxian's camera read (a property list). area: rectOfInterest
NSArray<AVMetadataObject *> *ForkCodesMake(NSData *codes, NSArray<NSString *> *types, CGRect area, CMTime time);
/// The same code somewhere else (a preview layer's coordinates). nil when it is not one of ours
AVMetadataObject *ForkCodeMoved(AVMetadataObject *object, CGPoint (^move)(CGPoint point));

/// Zoom, focus, exposure and torch: replaces them on the camera's own class, once
void ForkCamDeviceHook(AVCaptureDevice *device);
/// Sends what the app set on this camera to the one Nyxian just started
void ForkCamDeviceApply(AVCaptureDevice *device);
/// The app's settings end with the session
void ForkCamDeviceForget(void);
/// In ForkCamGuest: a session of this process runs on Nyxian's camera
BOOL ForkCamIsOn(void);

#endif /* PROCENVIRONMENT_FORKCAMPARTS_H */
