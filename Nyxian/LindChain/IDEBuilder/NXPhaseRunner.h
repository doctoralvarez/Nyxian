/*
 SPDX-License-Identifier: LicenseRef-EPSL-1.1

 Copyright (C) 2025 - 2026 emexlab

 This file is part of Nyxian.

 Licensed under the emexLabs Public Source License, version 1.1
 (EPSL 1.1).

 Private use and modification are permitted under the license.
 Redistribution of source or binaries, modified or unmodified,
 requires prior written permission from emexLabs.

 External deployment is subject to the source-availability
 requirements and other conditions of the license.

 Provided "AS IS", without warranty, to the extent permitted by law.

 See LICENSE for the full license terms.
*/

/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-11-29): forkProgress (this build's own progress) and
    forkQuiet (leave the hammer button alone), for parallel .ipa exports.
*/

#ifndef NXPHASERUNNER_H
#define NXPHASERUNNER_H

#import <MobileDevelopmentKit/MobileDevelopmentKit.h>

@interface NXPhaseRunner : MDKPhaseRunner
/* fork 1.0.0: a parallel .ipa export: the hammer button (the window's build) is left alone */
@property (atomic) BOOL forkQuiet;
/* fork 1.0.0: 0…1, this build's own progress */
@property (atomic, readonly) double forkProgress;
@end

#endif /* NXPHASERUNNER_H */
