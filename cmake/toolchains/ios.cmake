# Toolchain description for building RPCS3 on iOS targets.
#
# This file is expected to be consumed via `cmake -DCMAKE_TOOLCHAIN_FILE=` or the
# associated CMake presets. It configures cross-compilation against Apple's
# iOS SDKs for both device (arm64) and simulator (x86_64/arm64) builds while
# enforcing Hardened Runtime friendly defaults such as bitcode embedding and
# restricted symbol visibility.

# Require modern policies when the toolchain is consumed.
cmake_minimum_required(VERSION 3.25)

# CMake's built-in Apple platforms leverage the Darwin toolchain machinery. By
# overriding the system name to "iOS" we gain access to the generator logic in
# combination with Xcode / Ninja multi-arch builds.
set(CMAKE_SYSTEM_NAME iOS)

# Expose a user-configurable switch to differentiate between device and
# simulator SDKs. Accepted values:
#   * OS          – iPhone / iPad devices (default)
#   * SIMULATOR   – iOS simulator on Apple Silicon or Intel hosts
#   * SIMULATOR64 – legacy spelling for the simulator
if(NOT DEFINED IOS_PLATFORM)
    set(IOS_PLATFORM "OS" CACHE STRING "iOS platform to target (OS, SIMULATOR, SIMULATOR64)" FORCE)
endif()

string(TOUPPER "${IOS_PLATFORM}" _IOS_PLATFORM)

if(_IOS_PLATFORM STREQUAL "SIMULATOR" OR _IOS_PLATFORM STREQUAL "SIMULATOR64")
    set(_IOS_DEFAULT_SYSROOT iphonesimulator)
    # Simulator can target arm64 (Apple Silicon) or x86_64 (Intel).
    if(NOT DEFINED CMAKE_OSX_ARCHITECTURES)
        set(CMAKE_OSX_ARCHITECTURES "arm64;x86_64" CACHE STRING "Architectures for iOS simulator" FORCE)
    endif()
else()
    set(_IOS_DEFAULT_SYSROOT iphoneos)
    if(NOT DEFINED CMAKE_OSX_ARCHITECTURES)
        set(CMAKE_OSX_ARCHITECTURES "arm64" CACHE STRING "Architectures for iOS device" FORCE)
    endif()
endif()

# Resolve the SDK path via xcrun when available. This keeps the toolchain
# resilient to Xcode updates and custom developer dir settings.
find_program(_XCRUN_EXECUTABLE xcrun)
if(_XCRUN_EXECUTABLE)
    execute_process(
        COMMAND "${_XCRUN_EXECUTABLE}" --sdk "${_IOS_DEFAULT_SYSROOT}" --show-sdk-path
        OUTPUT_VARIABLE _IOS_SDK_PATH
        OUTPUT_STRIP_TRAILING_WHITESPACE
        RESULT_VARIABLE _XCRUN_RESULT
    )
    if(_XCRUN_RESULT EQUAL 0 AND _IOS_SDK_PATH)
        set(CMAKE_OSX_SYSROOT "${_IOS_SDK_PATH}" CACHE STRING "Resolved iOS SDK" FORCE)
    endif()
endif()

if(NOT DEFINED CMAKE_OSX_SYSROOT)
    # Fall back to the symbolic sysroot name. Xcode generators expand this at
    # configure time.
    set(CMAKE_OSX_SYSROOT "${_IOS_DEFAULT_SYSROOT}" CACHE STRING "Fallback iOS SDK" FORCE)
endif()

# Guard the minimum supported OS version. RPCS3 makes extensive use of C++20
# and newer Darwin APIs, so we default to iOS 15 which is the current minimum
# supported by our dependency stack. Projects can override this when invoking
# CMake.
if(NOT DEFINED CMAKE_OSX_DEPLOYMENT_TARGET)
    set(CMAKE_OSX_DEPLOYMENT_TARGET "15.0" CACHE STRING "Minimum iOS deployment target" FORCE)
endif()

# Tell CMake not to try to execute generated binaries during configure checks –
# this would fail for cross builds.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# Ensure consistent standard library selection.
set(CMAKE_C_COMPILER clang CACHE STRING "C compiler")
set(CMAKE_CXX_COMPILER clang++ CACHE STRING "C++ compiler")

# Enforce bitcode and hidden visibility to satisfy App Store and Hardened
# Runtime requirements. Consumers may opt-out by overriding the cache
# variables.
foreach(lang C CXX ASM)
    set(CMAKE_${lang}_FLAGS_INIT "-fembed-bitcode -fvisibility=hidden -fvisibility-inlines-hidden")
endforeach()

# Tighten linking defaults – dead strip unused symbols and disable executable
# stacks.
set(CMAKE_EXE_LINKER_FLAGS_INIT "-Wl,-dead_strip")
set(CMAKE_SHARED_LINKER_FLAGS_INIT "-Wl,-dead_strip")
set(CMAKE_MODULE_LINKER_FLAGS_INIT "-Wl,-dead_strip")

# Adopt iOS deployment best-practices.
set(CMAKE_IOS_INSTALL_COMBINED ON CACHE BOOL "Generate combined archives" FORCE)

# Tune how CMake finds dependencies when cross-compiling against the iOS SDK.
set(CMAKE_FIND_ROOT_PATH "${CMAKE_OSX_SYSROOT}")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
