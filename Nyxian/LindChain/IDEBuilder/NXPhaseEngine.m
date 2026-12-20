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
 Fork doctoralvarez/Nyxian — version 1.1.0
 Changelog:
  - 1.1.0 (2026-12-20 04:20 America/Mazatlan): C, Objective-C and linker flags of the build's Debug /
    Release configuration (ForkBuildSpeed configClangFlags / configLinkerFlags).
  - 1.0.0 (2026-11-15): the Swift driver gets ForkBuildSpeed's flags (one
    pass, -wmo, and -num-threads) when Settings › Toolchain › Speed and the
    memory allow it.
*/

#import <LindChain/IDEBuilder/NXPhaseEngine.h>
#import <LindChain/IDEBuilder/LDEFilesFinder.h>
#import <LindChain/IDEFoundation/NXUtils.h>
#import <Nyxian-Swift.h>

@implementation NXPhaseEngine

+ (instancetype)engineWithProject:(NXProject *)project
                            error:(NSError **)error
{
    /* finding code files */
    NSArray<NSString*> *swiftFiles = LDEFilesFinder(project.url.path, [NSSet setWithArray:@[@"swift"]], [NSSet setWithArray:@[@"Resources",@"Config"]]);
    NSArray<NSString*> *clangFiles = LDEFilesFinder(project.url.path, [NSSet setWithArray:@[@"c",@"cpp",@"m",@"mm"]], [NSSet setWithArray:@[@"Resources",@"Config"]]);
    if(swiftFiles == nil || clangFiles == nil)
    {
        if(error)
        {
            *error = [NSError errorWithDomain:@"org.emexlabs.nyxian.phaseengine" code:0 userInfo:@{ NSLocalizedDescriptionKey: @"Couldn't find code files, unknown error has occured." }];
        }
        return nil;
    }
    if([swiftFiles count] == 0 && [clangFiles count] == 0)
    {
        if(error)
        {
            *error = [NSError errorWithDomain:@"org.emexlabs.nyxian.phaseengine" code:0 userInfo:@{ NSLocalizedDescriptionKey: @"Nothing to build. No code files were found, please create a code file." }];
        }
        return nil;
    }
    
    /* crafting driver flags */
    NSMutableArray *driverFlags = [[NSMutableArray alloc] init];
    if(driverFlags == nil)
    {
        if(error)
        {
            *error = [NSError errorWithDomain:@"org.emexlabs.nyxian.phaseengine" code:0 userInfo:@{ NSLocalizedDescriptionKey: @"Out of memory." }];
        }
        return nil;
    }
    
    [driverFlags addObjectsFromArray:swiftFiles];
    [driverFlags addObjectsFromArray:clangFiles];
    [driverFlags addObject:@"-o"];
    [driverFlags addObject:project.machoURL.path];
    
    /* crafting phase engine */
    if([swiftFiles count] != 0)
    {
        [driverFlags addObjectsFromArray:project.projectConfig.swiftFlags];
        /* fork: one pass with the extra memory (Settings › Toolchain › Speed) */
        [driverFlags addObjectsFromArray:[ForkBuildSpeed extraSwiftFlagsWithSwiftFileCount:(NSInteger)swiftFiles.count]];
        [driverFlags addObject:@"-module-name"];
        [driverFlags addObject:NXMakeContentCodeFriendly(project.projectConfig.displayName)];
        /* fork 2.6.0 (Debug / Release, like Xcode): their C, Objective-C and linker flags */
        NSArray<NSString*> *clangFlags = [(project.projectConfig.compilerFlags ?: @[]) arrayByAddingObjectsFromArray:[ForkBuildSpeed configClangFlags]];
        NSArray<NSString*> *linkerFlags = [(project.projectConfig.linkerFlags ?: @[]) arrayByAddingObjectsFromArray:[ForkBuildSpeed configLinkerFlags]];
        return [self engineWithSwiftFlags:driverFlags withOtherClangFlags:clangFlags withOtherLinkerFlags:linkerFlags];
    }
    else
    {
        [driverFlags addObjectsFromArray:project.projectConfig.compilerFlags];
        /* fork 2.6.0 (Debug / Release, like Xcode) */
        [driverFlags addObjectsFromArray:[ForkBuildSpeed configClangFlags]];
        NSArray<NSString*> *linkerFlags = [(project.projectConfig.linkerFlags ?: @[]) arrayByAddingObjectsFromArray:[ForkBuildSpeed configLinkerFlags]];
        return [self engineWithClangFlags:driverFlags withOtherLinkerFlags:linkerFlags];
    }
}

@end
