/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-12-20): the microphone inside Nyxian, on the app's side.
*/

#ifndef PROCENVIRONMENT_FORKMICGUEST_H
#define PROCENVIRONMENT_FORKMICGUEST_H

/// When iOS refuses to record in this process, AVAudioRecorder and the taps on
/// AVAudioEngine's input node get their sound from Nyxian (ForkMicHost).
void ForkMicGuestInit(void);

#endif /* PROCENVIRONMENT_FORKMICGUEST_H */
