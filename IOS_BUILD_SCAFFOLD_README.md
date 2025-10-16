# RPCS3 iOS Build Scaffold

This scaffold establishes the foundational infrastructure for cross-compiling RPCS3 to iOS platforms (iPhone, iPad devices and simulators). It provides build system integration, dependency management strategy, and iOS-specific project configuration.

## What Has Been Implemented

### 1. Cross-Compilation Toolchain (`cmake/toolchains/ios.cmake`)

A comprehensive CMake toolchain file that configures iOS builds:

- **Multi-architecture support**: arm64 (device), x86_64/arm64 (simulator)
- **SDK resolution**: Automatic via `xcrun` or symbolic sysroot
- **Deployment target**: iOS 15.0 minimum (C++20 requirements)
- **Hardened runtime**: Bitcode embedding, hidden visibility, dead-stripping
- **Compiler selection**: Clang/LLVM with iOS SDK sysroot
- **Find root paths**: Proper cross-compilation library/header search

**Key Features:**
- `IOS_PLATFORM` variable to toggle between `OS` (device) and `SIMULATOR`
- Automatic architecture selection based on platform
- Integration with Xcode generator for seamless project generation

### 2. CMake Preset Configurations (`CMakePresetsIOS.json`)

Four pre-configured build variants:

| Preset Name | Platform | Architectures | Configuration |
|------------|----------|--------------|---------------|
| `ios-device-debug` | Device | arm64 | Debug symbols |
| `ios-device-release` | Device | arm64 | Optimized |
| `ios-simulator-debug` | Simulator | arm64, x86_64 | Debug symbols |
| `ios-simulator-release` | Simulator | arm64, x86_64 | Optimized |

**Preset Defaults:**
- JIT disabled (`WITH_LLVM=OFF`, `BUILD_LLVM=OFF`)
- Vulkan enabled for Metal translation (`USE_VULKAN=ON`)
- Qt/UI disabled (headless mode)
- FAudio, SDL, libevdev disabled (iOS incompatible)
- Bundled dependencies (no system packages)
- Xcode generator for IDE integration

**Usage:**
```bash
cmake --preset ios-device-release
cmake --build build-ios-device --config Release
```

### 3. iOS Platform Detection and Configuration

**Root CMakeLists.txt:**
- Detects `CMAKE_SYSTEM_NAME STREQUAL "iOS"` and sets `RPCS3_PLATFORM_IOS`
- Automatically disables incompatible features (see audit document)
- Forces appropriate cache variables for iOS constraints

**3rdparty/CMakeLists.txt Patches:**
- **OpenGL**: Conditional compilation, iOS uses `WITHOUT_OPENGL=1` define
- **GLEW**: Skipped on iOS (desktop GL extension loader)
- **libusb**: Falls back to dummy library if unavailable (no USB host on iOS)

**rpcs3/CMakeLists.txt Patches:**
- **Qt integration**: Skipped on iOS (`NOT RPCS3_PLATFORM_IOS`)
- **rpcs3_lib**: Skipped (desktop UI library)
- **rpcs3_qt**: Skipped (Qt GUI)
- **rpcs3_ios**: New Objective-C++ target for iOS

### 4. Minimal iOS Application (`rpcs3/main_ios.mm`)

Objective-C++ entry point demonstrating iOS integration:

**Features:**
- UIKit application lifecycle (`UIApplicationDelegate`)
- Locale initialization (POSIX compatibility)
- System info logging (via `utils::get_system_info()`)
- Minimal UI with label showing initialization
- Stubbed lifecycle methods (background, foreground, terminate)
- Framework linking (Foundation, UIKit)

**Purpose:**
- Proves end-to-end iOS cross-compilation viability
- Demonstrates Objective-C++ bridging with C++ emulator core
- Provides skeleton for future iOS UI development

**Build Target:**
```bash
xcodebuild -project build-ios-device/rpcs3.xcodeproj \
    -scheme rpcs3_ios -configuration Release
```

### 5. iOS Info.plist Template (`rpcs3/rpcs3_ios.plist.in`)

Bundle configuration for iOS app:

- **Bundle ID**: `net.rpcs3.ios`
- **Required capabilities**: arm64, Metal
- **Supported orientations**: Landscape (games), all (iPad)
- **Privacy permissions**: Microphone (voice chat), local network (multiplayer)
- **Background modes**: Audio (for continuous emulation audio)
- **File sharing**: Enabled for user game files
- **Network security**: Arbitrary loads allowed (game servers)

### 6. Documentation Suite

| Document | Purpose |
|----------|---------|
| **BUILDING_IOS.md** | Step-by-step build instructions, troubleshooting |
| **IOS_COMPATIBILITY_AUDIT.md** | Comprehensive audit of dependencies, subsystems |
| **IOS_BUILD_SCAFFOLD_README.md** | This file, scaffolding overview |

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                        iOS Toolchain                         │
│  cmake/toolchains/ios.cmake                                  │
│  - Sets CMAKE_SYSTEM_NAME=iOS                                │
│  - Configures SDK, architectures, deployment target          │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│                      CMake Presets                           │
│  CMakePresetsIOS.json                                        │
│  - Device: arm64, Xcode generator                            │
│  - Simulator: arm64+x86_64, Xcode generator                  │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│                  Root CMakeLists.txt                         │
│  - Detect RPCS3_PLATFORM_IOS                                 │
│  - Force disable: LLVM/JIT, Qt, FAudio, SDL, libevdev       │
│  - Add compile definition: RPCS3_PLATFORM_IOS               │
└────────────────────┬────────────────────────────────────────┘
                     │
         ┌───────────┴───────────┬────────────────────────────┐
         ▼                       ▼                            ▼
┌─────────────────┐   ┌─────────────────────┐   ┌────────────────────┐
│  3rdparty/      │   │  rpcs3/Emu/         │   │  rpcs3/            │
│  - OpenGL: Skip │   │  - Core emulator    │   │  - Skip Qt/GUI     │
│  - GLEW: Skip   │   │  - Interpreter only │   │  - Add rpcs3_ios   │
│  - libusb: Dummy│   │  - Vulkan (MoltenVK)│   │  - Obj-C++ main    │
└─────────────────┘   └─────────────────────┘   └────────────────────┘
```

---

## Dependency Configuration

### Enabled Dependencies (iOS-Compatible)

| Library | Status | Configuration |
|---------|--------|--------------|
| **Vulkan** | ✅ Via MoltenVK | `USE_VULKAN=ON`, `USE_SYSTEM_MVK=OFF` |
| **Cubeb** | ✅ CoreAudio | `USE_SYSTEM_CUBEB=OFF` (bundled) |
| **zlib** | ✅ Bundled | `USE_SYSTEM_ZLIB=OFF` |
| **libpng** | ✅ Bundled | `USE_SYSTEM_LIBPNG=OFF` |
| **yaml-cpp** | ✅ Bundled | Header-only |
| **wolfSSL** | ✅ Bundled | Crypto/TLS |
| **curl** | ✅ Bundled | Network |
| **ffmpeg** | ⚠️ Prebuilt | `USE_SYSTEM_FFMPEG=OFF` (requires iOS build) |

### Disabled Dependencies (iOS-Incompatible)

| Library | Reason | Replacement Strategy |
|---------|--------|---------------------|
| **LLVM** | JIT prohibited | Interpreter-only mode |
| **asmjit** | JIT prohibited | Disabled |
| **Qt6** | License + complexity | SwiftUI/UIKit (future) |
| **FAudio** | SDL3 dependency | Cubeb primary audio |
| **SDL3** | Limited iOS support | GameController framework |
| **libevdev** | Linux-specific | GameController framework |
| **libusb** | No USB host | N/A (iOS limitation) |
| **OpenGL/GLEW** | Desktop GL unavailable | Vulkan → Metal (MoltenVK) |

---

## Build Targets

### 1. `rpcs3_emu` (Core Emulator Library)

**Type:** Static library  
**Platform:** All (macOS, Linux, Windows, iOS)  
**Contents:**
- Cell CPU emulation (PPU/SPU interpreters)
- RSX graphics (Vulkan backend via MoltenVK on iOS)
- Audio backends (Cubeb with CoreAudio)
- Memory management, threading
- Loaders (ELF, PKG, ISO)
- Cell modules (HLE implementations)

**iOS-Specific:**
- Compiled with `-DRPCS3_PLATFORM_IOS`
- JIT recompilers excluded from build
- OpenGL backend excluded

### 2. `rpcs3_ios` (iOS Application)

**Type:** App bundle (`.app`)  
**Platform:** iOS device/simulator only  
**Entry Point:** `rpcs3/main_ios.mm`  
**Frameworks:**
- Foundation
- UIKit
- (future) Metal, GameController, AVFoundation

**Build:**
```bash
cmake --preset ios-device-release
xcodebuild -project build-ios-device/rpcs3.xcodeproj \
    -scheme rpcs3_ios -configuration Release \
    -destination 'generic/platform=iOS' \
    CODE_SIGN_IDENTITY="iPhone Developer"
```

**Output:** `build-ios-device/bin/rpcs3_ios.app`

---

## Xcode Integration

### Generating Xcode Project

```bash
cmake --preset ios-device-release
open build-ios-device/rpcs3.xcodeproj
```

### Xcode Configuration

1. **Select Target:** `rpcs3_ios`
2. **Signing & Capabilities:**
   - Set Development Team
   - Enable Automatic Signing
3. **Build Settings:**
   - Verify `IPHONEOS_DEPLOYMENT_TARGET = 15.0`
   - Verify `ARCHS = arm64` (device) or `arm64 x86_64` (simulator)
4. **Info.plist:** `rpcs3_ios.plist.in` (auto-generated)

### Running in Simulator

1. Select "iPhone 15 Pro" or similar simulator
2. Product → Run (Cmd+R)
3. Check Console for log output: "RPCS3 iOS headless application starting"

### Running on Device

1. Connect iPhone/iPad via USB or WiFi
2. Select device in Xcode
3. Product → Run
4. Trust developer certificate on device
5. App installs and launches

---

## Testing & Validation

### End-to-End Build Test

**Objective:** Verify iOS cross-compilation without errors

```bash
# Clean build
rm -rf build-ios-device build-ios-simulator

# Configure for device
cmake --preset ios-device-release

# Build (expect success)
cmake --build build-ios-device --config Release -- -sdk iphoneos

# Verify binary
file build-ios-device/rpcs3/Emu/Release-iphoneos/librpcs3_emu.a
# Output: Mach-O 64-bit object arm64

# Generate Xcode project
open build-ios-device/rpcs3.xcodeproj
```

**Expected Outcome:**
- ✅ CMake configuration succeeds
- ✅ Build completes without errors
- ✅ `librpcs3_emu.a` is arm64 Mach-O archive
- ✅ `rpcs3_ios.app` launches in simulator

### Unit Test Compatibility

**Current State:** Disabled on iOS (`BUILD_RPCS3_TESTS=OFF`)

**Future Work:**
- Enable tests in iOS Simulator (JIT allowed)
- Use Google Test with `xctest` wrapper
- CI/CD integration via GitHub Actions macOS runners

---

## Known Limitations & Workarounds

### 1. JIT Compilation Prohibited

**Limitation:** iOS devices block runtime code generation.

**Impact:**
- PPU/SPU LLVM recompilers are non-functional
- ASMJIT cannot emit executable code
- Emulation runs in interpreter-only mode (10-50x slower)

**Workarounds:**
- ✅ Interpreter mode enabled (low performance)
- 🔜 Ahead-of-Time (AOT) compilation (future research)
- 🔜 Static recompilation of known game binaries

**Simulator Exception:**
- iOS Simulator on macOS *can* use JIT (development only)
- Allows testing JIT codegen on simulator before deploying interpreter to device

### 2. OpenGL Not Available

**Limitation:** iOS only supports OpenGL ES (3.0) and Metal, not desktop OpenGL.

**Impact:**
- RPCS3's OpenGL backend cannot run on iOS
- GLEW (extension loader) is unused

**Workarounds:**
- ✅ Vulkan backend via MoltenVK (Vulkan→Metal translation)
- 🔜 Native Metal backend (future, best performance)
- ⚠️ OpenGL ES backend (possible, lower priority)

### 3. Qt Framework Impractical

**Limitation:** Qt for iOS requires commercial license and significant adaptation.

**Impact:**
- `rpcs3qt` GUI cannot build on iOS
- No game library browser, settings UI, etc.

**Workarounds:**
- ✅ Headless mode (current scaffold)
- 🔜 Native SwiftUI/UIKit interface (future)
- 🔜 Minimal configuration via JSON files

### 4. USB Peripherals Unsupported

**Limitation:** iOS does not expose USB host mode APIs.

**Impact:**
- libusb is non-functional
- USB gamepads, cameras, GunCon cannot connect

**Workarounds:**
- ✅ Dummy libusb library (build compatibility)
- 🔜 Bluetooth HID via CoreBluetooth (future)
- 🔜 MFi controllers via GameController framework

### 5. Sandboxed Filesystem

**Limitation:** iOS apps cannot access arbitrary filesystem paths.

**Impact:**
- Cannot read `/usr/share/rpcs3/` style paths
- Game ISOs, firmware, saves must be in app container

**Workarounds:**
- ✅ Map VFS to `Documents/rpcs3/` directory structure
- 🔜 iOS file picker (`UIDocumentPickerViewController`)
- 🔜 Bundle firmware in app bundle
- 🔜 iCloud Drive integration for game files

---

## Future Development Roadmap

### Phase 1: Core Validation (Current)
- ✅ Cross-compilation toolchain
- ✅ iOS CMake presets
- ✅ Minimal Objective-C++ entry point
- ✅ Dependency audit and patches
- 🔄 Build MoltenVK from submodule
- 🔄 Test Cubeb CoreAudio backend
- 🔄 Validate interpreter-only Cell emulation

### Phase 2: iOS-Native UI
- 🔜 SwiftUI game library browser
- 🔜 Settings panel (emulator config)
- 🔜 File picker for ISO/PKG/save import
- 🔜 Log viewer (live console output)
- 🔜 GameController framework input
- 🔜 Touch gesture mapping (analog sticks)

### Phase 3: Graphics & Audio
- 🔜 Test Vulkan rendering on iOS device
- 🔜 Profile MoltenVK performance overhead
- 🔜 Implement native Metal backend
- 🔜 Validate Cubeb audio latency
- 🔜 Background audio mode compliance

### Phase 4: Performance Optimization
- 🔜 Profile interpreter hot paths
- 🔜 Implement instruction trace cache
- 🔜 Optimize SPU vector ops with NEON
- 🔜 Research AOT compilation framework
- 🔜 Static recompilation of popular games

### Phase 5: Distribution
- 🔜 TestFlight beta testing
- 🔜 AltStore / Sideloadly packaging
- 🔜 Explore App Store compliance (unlikely)
- 🔜 Community jailbreak distribution

---

## Maintenance & Updates

### Keeping iOS Build in Sync

When upstream RPCS3 adds new dependencies or changes build system:

1. **Check 3rdparty/CMakeLists.txt:**
   - Add iOS conditionals for new dependencies
   - Test iOS compatibility of new libraries

2. **Update rpcs3/CMakeLists.txt:**
   - Ensure new targets respect `RPCS3_PLATFORM_IOS`
   - Skip desktop-only code (Qt, X11, etc.)

3. **Test Presets:**
   - Verify `ios-device-release` still builds
   - Check for new CMake options that need iOS overrides

4. **Document Changes:**
   - Update compatibility audit
   - Note new iOS-specific workarounds

### CI/CD Integration

**GitHub Actions Example:**
```yaml
name: iOS Build

on: [push, pull_request]

jobs:
  ios:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v3
        with:
          submodules: recursive
      
      - name: Install CMake
        run: brew install cmake
      
      - name: Configure iOS Build
        run: cmake --preset ios-device-release
      
      - name: Build
        run: cmake --build build-ios-device --config Release
      
      - name: Archive App
        run: |
          xcodebuild archive \
            -project build-ios-device/rpcs3.xcodeproj \
            -scheme rpcs3_ios \
            -archivePath ./rpcs3.xcarchive
      
      - name: Upload Artifact
        uses: actions/upload-artifact@v3
        with:
          name: rpcs3-ios
          path: rpcs3.xcarchive
```

---

## Contributing

### Adding iOS-Specific Features

1. **Use Conditional Compilation:**
   ```cpp
   #ifdef RPCS3_PLATFORM_IOS
   // iOS-specific code
   #import <Foundation/Foundation.h>
   #else
   // Desktop code
   #endif
   ```

2. **Objective-C++ Files:**
   - Use `.mm` extension for Obj-C++ files
   - Include C++ headers normally
   - Link required frameworks in `CMakeLists.txt`

3. **CMake Conditionals:**
   ```cmake
   if(RPCS3_PLATFORM_IOS)
       target_sources(rpcs3_emu PRIVATE ios_specific.mm)
       target_link_libraries(rpcs3_emu PRIVATE "-framework Metal")
   endif()
   ```

### Coding Standards

- Follow existing RPCS3 C++ style (ClangFormat)
- Use `LOG_CHANNEL` for logging (not `NSLog` directly)
- Avoid `@autoreleasepool` in hot paths (use sparingly)
- Prefer iOS 15+ APIs (minimum deployment target)

---

## Troubleshooting

### "No such file or directory: OpenGL/gl.h"
**Solution:** OpenGL is disabled on iOS. Ensure `WITHOUT_OPENGL=1` is defined.

### "Undefined symbols: _OBJC_CLASS_$_UIApplication"
**Solution:** Link UIKit framework: `target_link_libraries(... "-framework UIKit")`

### "Code signing failed"
**Solution:** Set Development Team in Xcode or via `DEVELOPMENT_TEAM` variable.

### "This application requires a simulator supporting..."
**Solution:** Select correct simulator architecture (arm64 for Apple Silicon, x86_64 for Intel).

### "Bitcode bundle not found"
**Solution:** Bitcode is deprecated in Xcode 14+. Remove `-fembed-bitcode` if targeting newer Xcode.

---

## References & Resources

- **CMake iOS Toolchains:** https://cmake.org/cmake/help/latest/manual/cmake-toolchains.7.html#cross-compiling-for-ios
- **Apple Developer Portal:** https://developer.apple.com/
- **MoltenVK:** https://github.com/KhronosGroup/MoltenVK
- **GameController Framework:** https://developer.apple.com/documentation/gamecontroller
- **iOS App Programming Guide:** https://developer.apple.com/library/archive/documentation/iPhone/Conceptual/iPhoneOSProgrammingGuide/

---

## Contact & Support

For questions about this iOS scaffold:
- **GitHub Issues:** https://github.com/RPCS3/rpcs3/issues
- **Discord:** https://discord.gg/rpcs3 (mention `#ios-port` if such channel exists)
- **Forums:** https://forums.rpcs3.net/

**Note:** This is experimental scaffolding. iOS port is not officially supported by RPCS3 maintainers as of this scaffolding implementation.
