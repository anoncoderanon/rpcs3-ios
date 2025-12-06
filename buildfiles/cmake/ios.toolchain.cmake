# CMake toolchain file for iOS
# Usage: cmake -DCMAKE_TOOLCHAIN_FILE=buildfiles/cmake/ios.toolchain.cmake ..

set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_SYSTEM_VERSION 15.0)
set(CMAKE_OSX_DEPLOYMENT_TARGET 15.0)

# Set the iOS SDK
set(CMAKE_OSX_SYSROOT iphoneos)

# For simulator builds, use:
# set(CMAKE_OSX_SYSROOT iphonesimulator)

# Set architectures (arm64 for devices, x86_64 for simulator)
set(CMAKE_OSX_ARCHITECTURES arm64)

# Enable bitcode (optional, may be deprecated)
# set(CMAKE_XCODE_ATTRIBUTE_ENABLE_BITCODE YES)

# Code signing settings (adjust as needed)
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "iPhone Developer")
set(CMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM "" CACHE STRING "Development Team ID")

# iOS-specific settings
set(IOS TRUE)
set(APPLE TRUE)
set(UNIX TRUE)

# Disable features not available on iOS
set(USE_DISCORD_RPC OFF CACHE BOOL "Discord RPC not available on iOS")
set(USE_GAMEMODE OFF CACHE BOOL "GameMode not available on iOS")

# Force static libraries where possible
set(BUILD_SHARED_LIBS OFF)

# iOS requires special entitlements for JIT
# Applications need to be signed with appropriate entitlements
message(STATUS "Configuring for iOS platform")
message(WARNING "iOS build requires special JIT entitlements for full functionality")
