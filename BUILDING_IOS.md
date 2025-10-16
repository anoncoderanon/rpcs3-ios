# Building RPCS3 for iOS

This document describes the build process and requirements for compiling RPCS3 on iOS platforms (iPhone, iPad devices and simulators).

## Prerequisites

- macOS with Xcode 15.0 or later installed
- CMake 3.28 or later
- iOS SDK 15.0 or later (included with Xcode)
- CocoaPods (optional, for managing iOS dependencies)

## iOS Build Constraints & Compatibility Gaps

### JIT Compilation
**Status**: Disabled on iOS devices; Simulator-only support  
iOS devices prohibit runtime code generation due to hardened runtime and App Store policies. RPCS3's PPU/SPU LLVM and ASMJIT recompilers cannot execute on physical devices. The simulator may support JIT in development builds.

**Solution**: Set `WITH_LLVM=OFF` and `BUILD_LLVM=OFF` in iOS builds. Future work may explore AOT (ahead-of-time) compilation strategies or interpreter-only modes.

### Qt Framework
**Status**: Limited iOS support  
Qt for iOS requires specific licensing and configuration. The current build system focuses on headless operation.

**Solution**: iOS presets exclude the Qt-based UI (`rpcs3qt`). Only the headless emulator core (`rpcs3_emu`) and a minimal CLI target are built.

### Graphics APIs
**Status**: Null renderer (headless)  
iOS does not support desktop OpenGL. Metal is the native graphics API.

**Current Solution**: 
- Use null renderer for headless operation (initial scaffold)
- OpenGL backend is disabled on iOS
- Vulkan backend is disabled (future: enable with MoltenVK)

**Future Work**:
- Enable `USE_VULKAN=ON` to use MoltenVK for Vulkan-to-Metal translation
- Set `USE_SYSTEM_MVK=OFF` to build MoltenVK from the submodule
- Implement native Metal backend (optimal performance)

### Audio Backends
**Status**: Cubeb with CoreAudio  
FAudio and SDL3 audio may have limited iOS support.

**Solution**: Use Cubeb which has native CoreAudio backend for iOS. FAudio and SDL are disabled in iOS presets.

### Input Handling
**Status**: Touch-based or MFi controller support required  
Desktop input libraries (libevdev, SDL gamepad) are Linux/Windows-specific.

**Solution**: Disable `USE_LIBEVDEV` and `USE_SDL`. Future work will integrate iOS-native UITouch and GameController framework.

### File System
**Status**: Sandboxed access  
iOS apps operate in a sandboxed environment with restricted filesystem access.

**Solution**: Configure VFS paths to use app-specific directories (Documents, Caches). This requires iOS-specific code in the VFS layer.

### Third-Party Dependencies

| Library | iOS Status | Notes |
|---------|-----------|-------|
| LLVM | ❌ Disabled | JIT not allowed on devices |
| asmjit | ❌ Disabled | Assembly JIT not allowed |
| Vulkan | 🔜 Future | Will use MoltenVK (Metal translation layer) |
| Cubeb | ✅ Supported | CoreAudio backend |
| FAudio | ❌ Disabled | SDL3 dependency issues |
| SDL3 | ❌ Disabled | Limited iOS testing |
| libusb | ⚠️ Limited | No USB host mode on iOS |
| wolfSSL | ✅ Supported | Works with iOS SDK |
| curl | ✅ Supported | Uses iOS network stack |
| ffmpeg | ✅ Supported | Requires custom build |
| Qt6 | ❌ Disabled | Headless mode only |
| yaml-cpp | ✅ Supported | Header-only compatible |
| zlib | ✅ Supported | System or bundled |
| stblib | ✅ Supported | Header-only |

## Build Instructions

### 1. Clone the Repository

```bash
git clone --recursive https://github.com/RPCS3/rpcs3.git
cd rpcs3
```

### 2. Configure with CMake Preset

For **iOS Device (arm64)**:
```bash
cmake --preset ios-device-release
```

For **iOS Simulator (x86_64/arm64)**:
```bash
cmake --preset ios-simulator-release
```

Available presets:
- `ios-device-debug` - Device build with debug symbols
- `ios-device-release` - Device build optimized
- `ios-simulator-debug` - Simulator build with debug symbols
- `ios-simulator-release` - Simulator build optimized

### 3. Build with CMake or Xcode

**Using CMake:**
```bash
cmake --build build-ios-device --config Release
```

**Using Xcode:**
```bash
open build-ios-device/rpcs3.xcodeproj
# Build from Xcode IDE (Cmd+B)
```

### 4. Code Signing & Provisioning

iOS builds require code signing. Configure in Xcode:
1. Open the project in Xcode
2. Select the target → Signing & Capabilities
3. Set your Development Team
4. Xcode will automatically create a provisioning profile

For command-line builds:
```bash
xcodebuild -project build-ios-device/rpcs3.xcodeproj \
    -scheme rpcs3_ios \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    CODE_SIGN_IDENTITY="iPhone Developer" \
    DEVELOPMENT_TEAM="YOUR_TEAM_ID"
```

### 5. Archive for Distribution

To create an `.ipa` for installation:
```bash
xcodebuild -project build-ios-device/rpcs3.xcodeproj \
    -scheme rpcs3_ios \
    -configuration Release \
    -archivePath ./build-ios-device/rpcs3.xcarchive \
    archive

xcodebuild -exportArchive \
    -archivePath ./build-ios-device/rpcs3.xcarchive \
    -exportPath ./build-ios-device/ \
    -exportOptionsPlist ExportOptions.plist
```

## Toolchain File Details

The iOS toolchain (`cmake/toolchains/ios.cmake`) configures:
- **System Name**: iOS
- **Architectures**: arm64 (device) or arm64+x86_64 (simulator)
- **Deployment Target**: iOS 15.0 minimum
- **SDK Resolution**: Via `xcrun` or symbolic sysroot
- **Compiler Flags**: `-fembed-bitcode`, `-fvisibility=hidden`
- **Linker Flags**: `-Wl,-dead_strip` (remove unused symbols)

## Preset Variables Reference

| Variable | Device | Simulator | Purpose |
|----------|--------|-----------|---------|
| `CMAKE_SYSTEM_NAME` | iOS | iOS | Target platform |
| `CMAKE_OSX_ARCHITECTURES` | arm64 | arm64;x86_64 | Build architectures |
| `IOS_PLATFORM` | OS | SIMULATOR | SDK selection |
| `WITH_LLVM` | OFF | OFF | Disable JIT (not allowed) |
| `USE_VULKAN` | OFF | OFF | Vulkan disabled by default (future MoltenVK integration) |
| `USE_PRECOMPILED_HEADERS` | OFF | OFF | Avoid PCH cross-compile issues |

## Dependency Package Management

For dependencies not built from source, consider:
- **vcpkg**: Supports iOS triplets (`arm64-ios`, `x64-ios-simulator`)
- **CocoaPods**: Some C++ libraries available as pods
- **Manual**: Prebuilt xcframeworks for ffmpeg, OpenSSL, etc.

Example with vcpkg:
```bash
vcpkg install zlib:arm64-ios
vcpkg install curl:arm64-ios
cmake --preset ios-device-release \
    -DCMAKE_TOOLCHAIN_FILE=path/to/vcpkg/scripts/buildsystems/vcpkg.cmake
```

## Troubleshooting

### Bitcode Compilation Failures
- Ensure all dependencies are built with `-fembed-bitcode`
- Disable bitcode in Xcode build settings if not required

### Code Signing Errors
- Verify your Apple Developer account is logged in to Xcode
- Check that `DEVELOPMENT_TEAM` matches your Team ID

### Missing Symbols
- Check that all required frameworks are linked (Foundation, CoreFoundation, UIKit, Metal, QuartzCore)
- Verify dead-stripping isn't removing needed symbols

### Simulator vs Device Mismatch
- Ensure you're building for the correct `IOS_PLATFORM`
- Clean build directories when switching between device and simulator

## Minimal Headless Target

The iOS build currently targets a minimal headless configuration suitable for:
- Emulation core testing
- Automated testing infrastructure
- Background processing (with iOS background modes)

Future UI integration will require:
- iOS-native UIKit or SwiftUI front-end
- Game Controller framework for input
- Metal rendering layer
- Touch gesture handling

## Next Steps & Future Work

1. **Interpreter-only mode**: Implement a non-JIT fallback for PPU/SPU
2. **iOS UI**: Native SwiftUI or UIKit interface
3. **MFi Controller support**: GameController framework integration
4. **Metal renderer**: Direct Metal backend without Vulkan translation
5. **AOT compilation**: Pre-compile game modules before launch
6. **Background modes**: Enable audio playback in background
7. **Sandboxed VFS**: iOS-aware virtual filesystem
8. **iCloud integration**: Save game sync across devices

## References

- [CMake iOS Cross-Compilation](https://cmake.org/cmake/help/latest/manual/cmake-toolchains.7.html#cross-compiling-for-ios-tvos-or-watchos)
- [Apple Developer Documentation](https://developer.apple.com/documentation/)
- [MoltenVK Documentation](https://github.com/KhronosGroup/MoltenVK)
- [iOS App Programming Guide](https://developer.apple.com/library/archive/documentation/iPhone/Conceptual/iPhoneOSProgrammingGuide/)
