/*
 Fork doctoralvarez/Nyxian - jittest 1.1.0
 Changelog:
  - 1.1.0 (2026-12-25 15:46 America/Mazatlan): StikDebug attached (universal.js: "Handling signal 1") but
    jittest kept waiting: P_TRACED did not show. It now also checks CS_DEBUGGED (csops, how JIT apps tell
    a debugger is there), and Enter in the Shell starts the test at once (after StikDebug shows
    "Handling signal 1").
  - 1.0.0 (2026-12-24 17:05 America/Mazatlan): can a process started from Nyxian Shell get JIT memory on
    iOS 26 with TXM? Step 1 of Node with JIT. It waits for a debugger (StikDebug with its universal.js
    script, attached to this process), asks it for a JIT region (brk #0xf00d, x16 = 1, the same "JIT call"
    universal.js answers), maps a second, writable view of that region (vm_remap), writes two instructions
    (mov w0, #42; ret) through it and runs them. "JIT OK: 42" means V8 could work the same way.
    Build and run in Nyxian Shell:  clang jittest.c -o jittest && ./jittest
    Needs proper testing.
*/
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/sysctl.h>
#include <sys/mman.h>
#include <mach/mach.h>
#include <libkern/OSCacheControl.h>
#include <sys/select.h>

extern int csops(pid_t pid, unsigned int ops, void *useraddr, size_t usersize);
#define CS_OPS_STATUS 0
#define CS_DEBUGGED 0x10000000

__attribute__((noinline, optnone, naked)) static void *JIT26PrepareRegion(void *addr, size_t len) {
    __asm__("mov x16, #1 \n brk #0xf00d \n ret");
}
__attribute__((noinline, optnone, naked)) static void JIT26Detach(void) {
    __asm__("mov x16, #0 \n brk #0xf00d \n ret");
}

static int debugged(void) {
    struct kinfo_proc info; size_t size = sizeof(info);
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid() };
    memset(&info, 0, sizeof(info));
    if (sysctl(mib, 4, &info, &size, NULL, 0) != 0) return 0;
    if ((info.kp_proc.p_flag & P_TRACED) != 0) return 1;
    uint32_t flags = 0;
    if (csops(getpid(), CS_OPS_STATUS, &flags, sizeof(flags)) == 0 && (flags & CS_DEBUGGED)) return 1;
    return 0;
}

/* Enter typed in the Shell (the person saw StikDebug attach) */
static int enter_pressed(void) {
    fd_set set; FD_ZERO(&set); FD_SET(0, &set);
    struct timeval none = { 0, 0 };
    if (select(1, &set, NULL, NULL, &none) > 0) { char b[64]; (void)read(0, b, sizeof(b)); return 1; }
    return 0;
}

int main(int argc, char **argv) {
    int wait = argc > 1 ? atoi(argv[1]) : 120;
    printf("jittest: pid %d. Attach StikDebug to this process now (script: universal.js); waiting %d s...\n", getpid(), wait);
    printf("jittest: when StikDebug shows \"Handling signal 1\", press Enter here if this does not go on by itself\n");
    fflush(stdout);
    int manual = 0;
    for (int i = 0; i < wait * 10 && !debugged(); i++) {
        if (enter_pressed()) { manual = 1; break; }
        usleep(100000);
    }
    if (!manual && !debugged()) { printf("jittest: no debugger attached: not tried (a brk without one would end the process)\n"); return 2; }
    printf("jittest: %s\n", manual ? "going on (Enter)" : "debugger attached"); fflush(stdout);

    size_t len = 16384;
    void *rx = JIT26PrepareRegion(NULL, len);
    if (rx == NULL || (uintptr_t)rx == 0xE0000069) { printf("jittest: the debugger gave no JIT region\n"); return 3; }
    printf("jittest: JIT region at %p\n", rx);

    vm_address_t rw = 0; vm_prot_t cur, max;
    kern_return_t kr = vm_remap(mach_task_self(), &rw, len, 0, VM_FLAGS_ANYWHERE, mach_task_self(),
                                (vm_address_t)rx, FALSE, &cur, &max, VM_INHERIT_NONE);
    if (kr != KERN_SUCCESS) { printf("jittest: vm_remap failed (%d)\n", kr); JIT26Detach(); return 4; }
    if (vm_protect(mach_task_self(), rw, len, FALSE, VM_PROT_READ | VM_PROT_WRITE) != KERN_SUCCESS) {
        printf("jittest: the writable view was refused\n"); JIT26Detach(); return 5;
    }
    uint32_t code[] = { 0x52800540 /* mov w0, #42 */, 0xd65f03c0 /* ret */ };
    memcpy((void *)rw, code, sizeof(code));
    sys_icache_invalidate(rx, sizeof(code));
    int (*fn)(void) = (int (*)(void))rx;
    int result = fn();
    printf("jittest: JIT OK: %d\n", result);
    JIT26Detach();
    printf("jittest: detached; the region stays usable\n");
    return result == 42 ? 0 : 6;
}
