#pragma once

// iOS platform detection header
// This header provides a unified way to detect iOS platform across the codebase

#if defined(__APPLE__)
# include <TargetConditionals.h>
# if TARGET_OS_IPHONE || TARGET_OS_IOS
#  define RPCS3_IOS 1
# else
#  define RPCS3_IOS 0
# endif
#else
# define RPCS3_IOS 0
#endif

// Convenience macro for iOS platform checks
#if RPCS3_IOS
# define IF_IOS(x) x
# define IF_NOT_IOS(x)
#else
# define IF_IOS(x)
# define IF_NOT_IOS(x) x
#endif
