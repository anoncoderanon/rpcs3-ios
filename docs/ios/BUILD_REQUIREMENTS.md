# iOS Build Requirements

This document outlines the requirements and setup process for building RPCS3 on iOS/iPadOS devices.

## Table of Contents
- [System Requirements](#system-requirements)
- [Development Environment](#development-environment)
- [Required Dependencies](#required-dependencies)
- [Optional Dependencies](#optional-dependencies)
- [Provisioning and Code Signing](#provisioning-and-code-signing)

## System Requirements

### Minimum Requirements
- **iOS Version**: iOS 15.0 or later
- **iPadOS Version**: iPadOS 15.0 or later
- **Device**: iPhone 8 / iPad (6th generation) or newer
- **Architecture**: ARM64 (A11 Bionic chip or newer)
- **Storage**: Minimum 8GB free space (20GB+ recommended for development builds)
- **Memory**: 4GB RAM minimum (6GB+ recommended)

### Recommended Configuration
- **iOS Version**: iOS 16.0 or later
- **Device**: iPhone 12 Pro / iPad Pro (2020) or newer
- **Architecture**: ARM64 (A14 Bionic chip or newer)
- **Storage**: 30GB+ free space
- **Memory**: 8GB+ RAM

### Build Machine Requirements
- **macOS**: macOS 13.0 Ventura or later
- **Xcode**: Xcode 15.0 or later
- **CMake**: 3.28.0 or later
- **Python**: 3.8 or later
- **Available Disk Space**: 50GB+ (for Xcode, dependencies, and build artifacts)

## Development Environment

### Xcode Setup

1. **Install Xcode from the Mac App Store**
   ```bash
   # Or via command line
   xcode-select --install
   ```

2. **Install Command Line Tools**
   ```bash
   sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
   ```

3. **Accept Xcode License**
   ```bash
   sudo xcodebuild -license accept
   ```

4. **Verify Installation**
   ```bash
   xcodebuild -version
   clang --version
   ```

### CMake Installation

Install CMake via Homebrew:
```bash
brew install cmake
```

Or download from [cmake.org](https://cmake.org/download/).

Verify installation:
```bash
cmake --version  # Should be 3.28.0 or higher
```

### Python Setup

Install Python 3.8+ via Homebrew:
```bash
brew install python@3.11
```

Add Python to your PATH if needed:
```bash
export PATH="/usr/local/opt/python@3.11/bin:$PATH"
```

## Required Dependencies

### Qt Framework for iOS

RPCS3 requires Qt 6.10.0 compiled for iOS. You have two options:

#### Option 1: Build Qt from Source (Recommended)
```bash
# Clone Qt repository
git clone https://code.qt.io/qt/qt5.git
cd qt5
git checkout v6.10.0

# Configure for iOS
./configure -platform macx-ios-clang -xplatform macx-ios-clang \
    -prefix $HOME/Qt/6.10.0/ios \
    -release -nomake tests -nomake examples \
    -qt-libpng -qt-libjpeg -qt-freetype \
    -no-framework

# Build (this will take several hours)
cmake --build . --parallel
cmake --install .
```

#### Option 2: Use Pre-built Binaries
Download from [Qt's online installer](https://www.qt.io/download-qt-installer) and select iOS components.

Set environment variable:
```bash
export Qt6_ROOT="$HOME/Qt/6.10.0/ios"
```

### MoltenVK (Metal to Vulkan Translation)

MoltenVK is required for Vulkan rendering on iOS:

```bash
# Install via Homebrew
brew install molten-vk

# Or build from source (handled by RPCS3 build system)
# The RPCS3 CMake will automatically fetch and configure MoltenVK for iOS
```

### LLVM for iOS

Required for PPU/SPU JIT recompilation:

```bash
# Install via Homebrew
brew install llvm

# Set environment variable
export LLVM_ROOT="/usr/local/opt/llvm"
```

### Additional Build Dependencies

Install via Homebrew:
```bash
brew install \
    ninja \
    pkg-config \
    zlib \
    libpng \
    hidapi \
    sdl3 \
    ffmpeg \
    glslang \
    wolfssl \
    miniupnpc \
    flatbuffers
```

## Optional Dependencies

### SDL3 (Enhanced Controller Support)
```bash
brew install sdl3
```

### FAudio (Alternative Audio Backend)
```bash
brew install faudio
```

### OpenCV (Camera/Computer Vision Support)
```bash
brew install opencv
```

## Provisioning and Code Signing

### Developer Account Setup

1. **Apple Developer Account**
   - Free account: Allows testing on personal devices (7-day certificate)
   - Paid account ($99/year): Required for distribution and longer certificates

2. **Create App ID**
   - Log in to [Apple Developer Portal](https://developer.apple.com)
   - Navigate to Certificates, Identifiers & Profiles
   - Create a new App ID: `com.yourcompany.rpcs3`

3. **Provisioning Profile**
   - Create a Development Provisioning Profile
   - Select your App ID and test devices
   - Download and install the profile

### Configure Xcode Signing

In your project settings:
1. Open `rpcs3.xcodeproj` (after CMake generation)
2. Select the RPCS3 target
3. Go to "Signing & Capabilities"
4. Select your Development Team
5. Ensure "Automatically manage signing" is enabled

### Entitlements Configuration

RPCS3 requires specific entitlements for iOS:

Create or modify `rpcs3_ios.entitlements`:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- Increased memory limit for emulation -->
    <key>com.apple.developer.kernel.increased-memory-limit</key>
    <true/>
    
    <!-- Allow JIT compilation (requires jailbreak or special provisioning) -->
    <key>com.apple.security.cs.allow-jit</key>
    <true/>
    
    <!-- Network access for RPCN -->
    <key>com.apple.developer.networking.networkextension</key>
    <array>
        <string>packet-tunnel-provider</string>
    </array>
    
    <!-- File access for games and saves -->
    <key>com.apple.security.files.user-selected.read-write</key>
    <true/>
    
    <!-- Game controller support -->
    <key>com.apple.developer.game-controller</key>
    <true/>
</dict>
</plist>
```

**Note**: JIT compilation is restricted on iOS. For non-jailbroken devices, you'll need to:
- Use AltStore/Sideloadly with "Enable JIT" option
- Or use the debugger method: `Debug > Attach to Process by PID or Name`
- Or enable Developer Mode on iOS 16+ and use debugserver

### Developer Mode (iOS 16+)

For iOS 16 and later:
1. Go to Settings > Privacy & Security > Developer Mode
2. Enable Developer Mode
3. Restart your device
4. This allows running development builds without additional tools

## Build Configuration Options

Key CMake options for iOS builds:

```bash
# Architecture
-DCMAKE_OSX_ARCHITECTURES=arm64

# iOS SDK
-DCMAKE_SYSTEM_NAME=iOS
-DCMAKE_OSX_DEPLOYMENT_TARGET=15.0

# Metal/Vulkan via MoltenVK
-DUSE_VULKAN=ON
-DUSE_SYSTEM_MVK=OFF  # Build MoltenVK from source

# Disable incompatible features
-DUSE_LLVM=ON  # Keep for PPU/SPU recompilation if supported
-DUSE_DISCORD_RPC=OFF  # Discord RPC not available on iOS
-DUSE_LIBEVDEV=OFF  # Linux-specific input

# Enable iOS-optimized features
-DUSE_SDL=ON  # For MFi controller support
-DUSE_FAUDIO=ON  # iOS-compatible audio backend
```

## Troubleshooting

### Common Issues

**Issue**: "No iOS SDK found"
```bash
# Solution: Ensure Xcode and command line tools are properly installed
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcodebuild -showsdks
```

**Issue**: "Code signing failed"
- Verify your Apple Developer account is active
- Check provisioning profile is valid and includes your device UDID
- Ensure bundle identifier matches your App ID

**Issue**: "JIT compilation crashes"
- For non-jailbroken devices, ensure JIT is enabled via AltStore or debugger
- Consider using interpreter mode (slower but doesn't require JIT)

**Issue**: "Insufficient memory"
- Close background apps
- Use device with 6GB+ RAM for better stability
- Enable the increased memory limit entitlement

## Next Steps

After setting up your environment:
1. Review [ENVIRONMENT_SETUP.md](ENVIRONMENT_SETUP.md) for detailed configuration
2. See [BUILDING_IOS.md](../BUILDING.md#ios) for build instructions
3. Check [DEBUGGING.md](DEBUGGING.md) for debugging workflows
4. Read [PLATFORM_CAVEATS.md](PLATFORM_CAVEATS.md) for iOS-specific limitations

## Additional Resources

- [Apple Developer Documentation](https://developer.apple.com/documentation/)
- [MoltenVK Documentation](https://github.com/KhronosGroup/MoltenVK)
- [Qt for iOS](https://doc.qt.io/qt-6/ios.html)
- [iOS App Programming Guide](https://developer.apple.com/library/archive/documentation/iPhone/Conceptual/iPhoneOSProgrammingGuide/)
