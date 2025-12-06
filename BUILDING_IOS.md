# Building RPCS3 for iOS

This document provides instructions for building RPCS3 for iOS devices.

## Requirements

- macOS with Xcode 14.0 or later
- iOS 15.0 or later target device
- CMake 3.28 or later
- Apple Developer account (for code signing)
- For JIT: Special entitlements or jailbroken device

## Important Limitations

### JIT Compilation
iOS restricts dynamic code generation (JIT) by default. RPCS3's PPU and SPU recompilers require JIT to function efficiently. Options:

1. **AltStore/SideStore**: Use AltStore or SideStore which provide JIT enablement for sideloaded apps
2. **Jailbreak**: On jailbroken devices, JIT works without restrictions
3. **Development Certificate**: Apps signed with a developer certificate can request JIT permissions
4. **Interpreter Mode**: Fall back to slower interpreter mode (requires code changes)

### Memory Limitations
- iOS has strict memory limits (varies by device)
- PS3 games require significant RAM (some need 4GB+)
- Only recent iOS devices with 6GB+ RAM recommended

### File System
- iOS uses a sandboxed file system
- Games must be installed within the app's documents directory
- Use iTunes File Sharing or the Files app to transfer game data

## Building

### Using CMake

```bash
# Configure for iOS device
cmake -B build-ios \
    -DCMAKE_TOOLCHAIN_FILE=buildfiles/cmake/ios.toolchain.cmake \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM="YOUR_TEAM_ID"

# Build
cmake --build build-ios --config Release

# The app bundle will be in build-ios/bin/rpcs3.app
```

### Using Xcode

```bash
# Generate Xcode project
cmake -B build-ios -G Xcode \
    -DCMAKE_TOOLCHAIN_FILE=buildfiles/cmake/ios.toolchain.cmake \
    -DCMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM="YOUR_TEAM_ID"

# Open in Xcode
open build-ios/rpcs3.xcodeproj
```

Then build and deploy from Xcode.

## Code Signing

You'll need to configure code signing in one of these ways:

### Automatic Signing (Recommended)
Set your development team ID:
```bash
-DCMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM="YOUR_TEAM_ID"
```

### Manual Signing
1. Build the app
2. Sign manually with appropriate entitlements:
```bash
codesign -s "iPhone Developer" \
    --entitlements entitlements.plist \
    build-ios/bin/rpcs3.app
```

## Entitlements

Create an `entitlements.plist` file for JIT support:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.cs.allow-jit</key>
    <true/>
    <key>com.apple.security.cs.allow-unsigned-executable-memory</key>
    <true/>
    <key>com.apple.security.cs.disable-executable-page-protection</key>
    <true/>
    <key>com.apple.private.memorystatus</key>
    <true/>
    <key>get-task-allow</key>
    <true/>
</dict>
</plist>
```

Note: Most of these entitlements require special provisioning profiles or a jailbroken device.

## Installation

### Using Xcode
- Connect your iOS device
- Select your device as the target
- Build and run from Xcode

### Using AltStore/SideStore
1. Build the IPA:
   ```bash
   # Create IPA from app bundle
   mkdir Payload
   cp -r build-ios/bin/rpcs3.app Payload/
   zip -r rpcs3.ipa Payload
   rm -rf Payload
   ```

2. Install using AltStore/SideStore on your device
3. Enable JIT using AltStore's JIT enablement feature

### Manual Installation
Use `ios-deploy` or `libimobiledevice`:
```bash
ios-deploy --bundle build-ios/bin/rpcs3.app
```

## Running

1. Launch RPCS3 on your iOS device
2. Use the Files app or iTunes File Sharing to copy game files to RPCS3's documents directory
3. Configure RPCS3 settings (touch controls, performance, etc.)
4. If using AltStore, enable JIT before running games

## Performance

- Performance varies significantly by device
- iPhone 14 Pro and iPad Pro (M1/M2) recommended
- Some games may not be playable due to performance/memory constraints
- Interpreter mode (if JIT unavailable) will be very slow

## Touch Controls

iOS build includes touch control support:
- Virtual gamepad overlay
- Touch gestures for camera control
- On-screen keyboard for text entry

## Troubleshooting

### JIT Not Working
- Ensure you're using AltStore/SideStore and have enabled JIT
- Check that entitlements are properly signed
- On non-jailbroken devices, may need to re-enable JIT each time the app is launched

### Memory Issues
- Close other apps to free memory
- Try games with lower memory requirements
- Use lower resolution settings in RPCS3

### Build Failures
- Ensure Xcode command-line tools are installed: `xcode-select --install`
- Check that your CMake version is 3.28+
- Verify all submodules are initialized: `git submodule update --init --recursive`

## Known Issues

- Qt UI is disabled in iOS builds (uses native iOS UI or headless mode)
- Some features may be unavailable due to iOS restrictions
- Save states may have compatibility issues
- Network features may be limited

## Support

iOS port is experimental. For issues specific to iOS:
1. Check GitHub issues for similar problems
2. Provide device model, iOS version, and RPCS3 version
3. Include relevant logs from the app's Documents directory

## Legal Note

You must own the original PS3 games and system files to use RPCS3 legally. Distribution of copyrighted material is illegal.
