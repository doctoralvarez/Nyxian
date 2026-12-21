/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-12-20): the camera (with sound) inside Nyxian, on the app's side.
*/

#ifndef PROCENVIRONMENT_FORKCAMGUEST_H
#define PROCENVIRONMENT_FORKCAMGUEST_H

/// AVCaptureSession gets its picture and sound from Nyxian (ForkCamHost, ForkMicHost)
/// when it has a microphone, or when iOS refuses the camera in this process.
void ForkCamGuestInit(void);

#endif /* PROCENVIRONMENT_FORKCAMGUEST_H */
