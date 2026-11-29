/*
 * MIT License
 *
 * Copyright (c) 2026 emexlab
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */

/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-11-29): fix for "ld64.lld: error: unknown argument
    '-enable-linkonceodr-outlining'" + "must specify -arch" when a project
    links many object files (more than 64 arguments, e.g. 27 Swift files).
    "ld64.lld" was pushed at the END of the argument storage AFTER the
    C-string pointers had been taken: once the storage was full the vector
    grew and moved its strings, so the pointers of the short arguments
    (kept inside the string itself: "-mllvm", "-arch", "arm64"...) pointed
    to freed memory, and lld read garbage or nothing in their place, while
    the long ones (kept outside) survived. Now "ld64.lld" goes into the
    storage first and the pointers are taken last.
    Protections: an LLVM option that arrives without its "-mllvm" gets one;
    "-arch arm64" is added if it is missing; the argument list is released;
    a failed link reports the number of arguments (and the command when an
    argument was not understood) in Issues.
*/

#include <CoreCompiler/CCLinker.h>
#include <CoreCompiler/CCUtils.h>
#include <CoreCompiler/CCUtilsPrivate.h>
#include <lld/Common/Driver.h>
#include <lld/Common/ErrorHandler.h>
#include <llvm/ADT/ArrayRef.h>
#include <llvm/Support/raw_ostream.h>
#include <llvm/Support/CrashRecoveryContext.h>
#include <lld/Common/CommonLinkerContext.h>
#include <os/lock.h>
#include <string>

namespace lld {
namespace macho {

bool link(llvm::ArrayRef<const char *> args, llvm::raw_ostream &stdoutOS,
          llvm::raw_ostream &stderrOS, bool exitEarly, bool disableOutput);

} // namespace macho
} // namespace lld

/* fork 1.0.0: LLVM options that must go after "-mllvm" when they reach the linker */
static bool ForkIsLLVMOption(const std::string &a)
{
    static const char *prefixes[] = {
        "-enable-linkonceodr-outlining",
        "-enable-machine-outliner",
        "-machine-outliner-reruns",
        "-enable-linkonceodr-ir-outlining",
        nullptr
    };
    for(int i = 0; prefixes[i] != nullptr; i++)
    {
        if(a.rfind(prefixes[i], 0) == 0)
        {
            return true;
        }
    }
    return false;
}

/* fork 1.0.0: repairs the argument list before lld reads it */
static void ForkSanitizeLinkerArguments(llvm::SmallVector<std::string, 64> &args)
{
    llvm::SmallVector<std::string, 64> out;
    out.reserve(args.size() + 4);
    bool hasArch = false;
    for(size_t i = 0; i < args.size(); i++)
    {
        const std::string &a = args[i];
        if(a == "-mllvm")
        {
            out.push_back(a);
            if(i + 1 < args.size())
            {
                out.push_back(args[i + 1]);
                i++;
            }
            continue;
        }
        if(a == "-arch")
        {
            hasArch = true;
        }
        if(ForkIsLLVMOption(a))
        {
            /* arrived without its "-mllvm": give it one */
            out.push_back("-mllvm");
        }
        out.push_back(a);
    }
    if(!hasArch)
    {
        out.push_back("-arch");
        out.push_back("arm64");
    }
    args.swap(out);
}

Boolean CCLinkerJobExecute(CCJobRef job,
                           CFArrayRef *outDiagnostics)
{
    static os_unfair_lock lock = OS_UNFAIR_LOCK_INIT;
    os_unfair_lock_lock(&lock);
    
    assert(job != nullptr);
    assert(CCJobGetType(job) == kCCJobTypeLinker);
    
    CFArrayRef argsArray = CCJobCreateArguments(CFGetAllocator(job), job);
    
    llvm::SmallVector<std::string, 64> argStorage = CCArrayToStringVector(argsArray);
    if(argsArray != nullptr)
    {
        CFRelease(argsArray);
    }
    
    /* fork 1.0.0: protections, then "ld64.lld" first, and only then the C strings
       (adding to argStorage after taking the pointers could move the strings) */
    ForkSanitizeLinkerArguments(argStorage);
    argStorage.insert(argStorage.begin(), std::string("ld64.lld"));   /* have to inject */
    llvm::SmallVector<const char *, 64> Args = StringVectorToCStrings(argStorage);
    
    std::string errBuf;
    int retCode;
    
    llvm::CrashRecoveryContext CRC;
    CRC.RunSafely([&]{
        const lld::DriverDef drivers[] = {
            {lld::Darwin, &lld::macho::link},
        };
        
        llvm::raw_string_ostream errStream(errBuf);
        
        lld::Result result = lld::lldMain(Args, errStream, errStream, drivers);
        
        errStream.flush();
        retCode = result.retCode;
        
        lld::CommonLinkerContext::destroy();
    });
    
    CFAllocatorRef allocator = CFGetAllocator(job);
    CFMutableArrayRef result = CFArrayCreateMutable(allocator, 1, &kCFTypeArrayCallBacks);
    
    if(!errBuf.empty())
    {
        if(errBuf.back() == '\n')
        {
            errBuf.pop_back();
        }
        
        /* process error returns */
        if(result == nullptr)
        {
            os_unfair_lock_unlock(&lock);
            return retCode == 0;
        }
        
        CCDiagnosticLevel level = (retCode == 0) ? kCCDiagnosticLevelWarning : kCCDiagnosticLevelError;
        /* fork 1.0.0: what the linker received, to tell a bad argument list from a code problem */
        if(retCode != 0)
        {
            errBuf += "\n(linker arguments: " + std::to_string(argStorage.size()) + ")";
            if(errBuf.find("unknown argument") != std::string::npos || errBuf.find("must specify") != std::string::npos)
            {
                std::string command;
                for(const std::string &a : argStorage)
                {
                    if(command.size() > 6000) { command += " ..."; break; }
                    command += (command.empty() ? "" : " ") + a;
                }
                errBuf += "\nlinker command: " + command;
            }
        }
        CFStringRef message = CFStringCreateWithCString(allocator, errBuf.c_str(), kCFStringEncodingUTF8);
        CCDiagnosticRef diagnosticRef = CCDiagnosticCreate(allocator, kCCDiagnosticTypeInternal, level, CFSTR("linker"), nullptr, message);
        CFRelease(message);
        if(diagnosticRef != nullptr)
        {
            CFArrayAppendValue(result, diagnosticRef);
            CFRelease(diagnosticRef);
        }
    }
    
    if(outDiagnostics != nullptr)
    {
        *outDiagnostics = result;
    }
    
    os_unfair_lock_unlock(&lock);
    
    return retCode == 0;
}
