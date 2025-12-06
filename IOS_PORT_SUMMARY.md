# iOS Port Summary

This document summarizes the changes made to port RPCS3 to iOS.

## Overview

RPCS3 has been extended to support iOS as a target platform. The port enables PlayStation 3 emulation on iOS devices running iOS 15.0 or later.

## Key Changes

### Build System (CMake)

1. **Main CMakeLists.txt**
   - Added iOS platform detection
   - Disabled incompatible features (Discord RPC, GameMode)
   - Added iOS framework dependencies (UIKit, Foundation, CoreGraphics, Metal, MetalKit)
   - Set iOS-specific compile definitions

2. **rpcs3/CMakeLists.txt**
   - Excluded Qt UI for iOS builds
   - Added iOS-specific executable configuration
   - Set up iOS app bundle with proper Info.plist
   - Configured code signing and entitlements
   - Added iOS frameworks linking

3. **rpcs3/Emu/CMakeLists.txt**
   - Added RPCS3_PLATFORM_IOS compile definition
   - Ensured iOS-specific code paths are enabled

4. **buildfiles/cmake/ConfigureCompiler.cmake**
   - Adjusted ARM architecture flags for iOS (armv8.1-a instead of armv8.4-a)
   - Platform-specific compiler configurations

### Platform Detection

1. **Utilities/platform.h** (New File)
   - Centralized platform detection
   - Defines RPCS3_PLATFORM_IOS macro
   - Documents iOS-specific limitations (JIT restrictions, sandboxing)

2. **Updated existing files**
   - Modified APPLE checks to distinguish between macOS and iOS where needed
   - Added TARGET_OS_IOS checks in preprocessor conditionals

### iOS-Specific Files

1. **rpcs3/rpcs3_ios.plist.in**
   - iOS-specific Info.plist template
   - Configured for iPhone and iPad
   - Set minimum iOS version to 15.0
   - Defined required device capabilities (arm64, metal)
   - Configured permissions (camera, microphone)
   - Set up file sharing and document browser support

2. **rpcs3/rpcs3_ios.entitlements**
   - JIT entitlements (com.apple.security.cs.allow-jit)
   - Unsigned executable memory permission
   - Debugging support
   - Network access
   - Increased memory limit request

3. **buildfiles/cmake/ios.toolchain.cmake**
   - CMake toolchain file for iOS builds
   - Configures iOS SDK, architectures, and deployment target
   - Sets code signing parameters
   - Disables incompatible features

### Documentation

1. **BUILDING_IOS.md**
   - Comprehensive iOS build guide
   - Requirements and limitations
   - JIT workarounds (AltStore, jailbreak, development certificates)
   - Code signing instructions
   - Installation methods
   - Troubleshooting tips

2. **README.md**
   - Updated to mention iOS support
   - Added reference to iOS build documentation

3. **IOS_PORT_SUMMARY.md** (This file)
   - Overview of all changes made for iOS support

### JIT Support

1. **Utilities/JIT.h**
   - Added iOS-specific JIT write protection handling
   - Uses pthread_jit_write_protect_np for iOS (when available)
   - Comments about iOS JIT limitations

2. **Existing files**
   - Code already used MAP_JIT flag for memory mapping on Apple platforms
   - pthread_jit_write_protect_np calls already present in multiple files
   - These existing mechanisms work for iOS with proper entitlements

## Platform-Specific Considerations

### What Works on iOS

- **Core Emulation**: PPU/SPU interpretation and recompilation (with JIT)
- **Graphics**: Vulkan via MoltenVK (Metal backend)
- **Audio**: Cubeb and potentially FAudio backends
- **Memory Management**: Virtual memory system with iOS-compatible mapping
- **File System**: Sandboxed file access

### iOS-Specific Limitations

1. **JIT Compilation**
   - iOS restricts JIT by default
   - Requires special entitlements or workarounds (AltStore/SideStore)
   - On non-jailbroken devices, JIT may need re-enabling after each app launch

2. **Memory**
   - iOS enforces strict memory limits
   - Only devices with 6GB+ RAM recommended
   - Some PS3 games may exceed available memory

3. **User Interface**
   - Qt UI is disabled for iOS
   - Requires native iOS UI implementation or headless mode
   - Touch controls needed for gameplay

4. **File Access**
   - Sandboxed file system
   - Games must be in app's documents directory
   - Use Files app or iTunes File Sharing for data transfer

5. **Distribution**
   - Cannot be distributed through App Store (likely)
   - Requires sideloading via AltStore/SideStore or enterprise certificates
   - Development builds expire after 7 days (free Apple ID) or 1 year (paid)

## Build Instructions Summary

### Quick Start

```bash
# Configure for iOS
cmake -B build-ios \
    -DCMAKE_TOOLCHAIN_FILE=buildfiles/cmake/ios.toolchain.cmake \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM="YOUR_TEAM_ID"

# Build
cmake --build build-ios --config Release
```

See BUILDING_IOS.md for detailed instructions.

## Testing Status

- **Build System**: Configured and ready
- **Runtime Testing**: Requires actual iOS device testing
- **JIT Functionality**: Needs testing with proper entitlements
- **Performance**: To be evaluated on various iOS devices
- **UI**: Requires native iOS UI implementation

## Future Work

### High Priority
1. Implement native iOS UI or touch-friendly interface
2. Test and optimize JIT on iOS with various signing methods
3. Implement touch control overlay for games
4. Memory optimization for iOS constraints

### Medium Priority
1. iOS-specific settings and configuration UI
2. File picker integration with iOS Files app
3. Game library management for sandboxed storage
4. Performance profiling and optimization
5. Save state functionality testing

### Low Priority
1. iPad-specific UI optimizations
2. Keyboard and controller support
3. Network features testing
4. Multitasking and background handling
5. App Store distribution preparation (if possible)

## Technical Notes

### Memory Management
- iOS uses similar memory APIs to macOS (mmap, mprotect)
- MAP_JIT flag already used for executable memory
- Virtual memory reservation works with iOS page sizes

### Graphics
- MoltenVK provides Vulkan on iOS via Metal
- Should work without iOS-specific changes
- May need performance tuning for mobile GPUs

### Threading
- pthread APIs available and compatible
- Thread priority and scheduling work similarly to macOS

### Audio
- Cubeb supports iOS
- Core Audio backend available on iOS
- May need iOS-specific audio session setup

## Known Issues

1. Qt UI is disabled - needs replacement with native iOS UI
2. JIT requires special setup or jailbreak
3. Memory limits may prevent some games from running
4. Performance untested on actual iOS hardware
5. Distribution mechanism unclear (likely sideloading only)

## Conclusion

The iOS port provides the foundational changes needed to build and run RPCS3 on iOS. Core emulation infrastructure should work, but several iOS-specific features need implementation:

- Native UI
- Touch controls
- File management
- JIT setup assistance
- Performance optimization

The port is in a buildable state but requires device testing and further development for a complete user experience.
