#pragma once

// Platform detection header for RPCS3
// Centralizes platform detection and iOS-specific defines

// iOS detection
#if defined(__APPLE__)
    #include <TargetConditionals.h>
    #if TARGET_OS_IOS || TARGET_IPHONE_SIMULATOR
        #define RPCS3_PLATFORM_IOS 1
    #else
        #define RPCS3_PLATFORM_MACOS 1
    #endif
#elif defined(_WIN32)
    #define RPCS3_PLATFORM_WINDOWS 1
#elif defined(__linux__)
    #define RPCS3_PLATFORM_LINUX 1
#elif defined(__FreeBSD__) || defined(__DragonFly__) || defined(__NetBSD__) || defined(__OpenBSD__)
    #define RPCS3_PLATFORM_BSD 1
#endif

// iOS has specific limitations
#ifdef RPCS3_PLATFORM_IOS
    // iOS restricts JIT by default (requires special entitlements)
    #ifndef RPCS3_IOS_JIT_ENABLED
        #define RPCS3_IOS_JIT_RESTRICTED 1
    #endif
    
    // iOS uses sandboxed file system
    #define RPCS3_IOS_SANDBOXED 1
#endif
