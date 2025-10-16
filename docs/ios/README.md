# RPCS3 iOS Documentation

Comprehensive documentation for building, running, and debugging RPCS3 on iOS and iPadOS devices.

## Quick Links

### Getting Started
- **[Build Requirements](BUILD_REQUIREMENTS.md)** - System requirements, Xcode setup, dependencies, and provisioning
- **[Environment Setup](ENVIRONMENT_SETUP.md)** - Project configuration, firmware installation, storage, controllers

### Development
- **[Debugging Workflows](DEBUGGING.md)** - LLDB debugging, Xcode Instruments, profiling, and crash analysis
- **[Architecture Overview](ARCHITECTURE.md)** - Metal backend, input/audio systems, UI shell, threading model

### Reference
- **[Platform Caveats](PLATFORM_CAVEATS.md)** - iOS-specific limitations, restrictions, known issues, and workarounds

## Overview

RPCS3 on iOS brings PlayStation 3 emulation to iPhone and iPad devices. This port leverages Apple's Metal graphics API through MoltenVK, supports various input methods including touch controls and Bluetooth controllers, and integrates with iOS system features.

### Key Features

- ✅ **Vulkan Rendering** via MoltenVK translation to Metal
- ✅ **Multiple Input Options**: Touch controls, MFi controllers, DualShock 4, DualSense, Xbox controllers
- ✅ **Audio Support** via FAudio and Cubeb (CoreAudio backend)
- ✅ **iOS Integration**: Files app, Share sheet, iCloud Drive, widgets
- ⚠️ **JIT Support**: Available on jailbroken devices or via workarounds (AltStore, debugger)
- ⚠️ **Performance**: Near-native with JIT; interpreter fallback without JIT (slower)

### System Requirements

**Minimum:**
- iOS 15.0+ or iPadOS 15.0+
- iPhone 8 / iPad (6th gen) or newer
- 4GB RAM
- 8GB free storage

**Recommended:**
- iOS 16.0+ or iPadOS 16.0+
- iPhone 12 Pro / iPad Pro (2020) or newer  
- 6GB+ RAM
- 30GB+ free storage

### Quick Start Guide

1. **Setup Development Environment**
   - macOS 13.0+ with Xcode 15.0+
   - Install CMake, Qt 6.10.0 for iOS
   - See [Build Requirements](BUILD_REQUIREMENTS.md)

2. **Build RPCS3 for iOS**
   ```bash
   cmake -B build-ios -G Xcode \
       -DCMAKE_SYSTEM_NAME=iOS \
       -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
       -DQt6_ROOT="$HOME/Qt/6.10.0/ios" \
       -DUSE_VULKAN=ON
   open build-ios/rpcs3.xcodeproj
   ```

3. **Install PS3 Firmware**
   - Download from [PlayStation's official site](https://www.playstation.com/support/)
   - Transfer to device and install via RPCS3

4. **Add Games and Play**
   - Transfer game files via Files app
   - Connect controller or use touch controls
   - Launch games from RPCS3 game library

## Documentation Structure

```
docs/ios/
├── README.md                    # This file - overview and navigation
├── BUILD_REQUIREMENTS.md        # Build prerequisites and dependencies
├── ENVIRONMENT_SETUP.md         # Configuration, firmware, storage, controllers
├── DEBUGGING.md                 # LLDB, Instruments, profiling tools
├── PLATFORM_CAVEATS.md          # iOS-specific limitations and workarounds
└── ARCHITECTURE.md              # Technical architecture and diagrams
```

## Platform-Specific Considerations

### JIT Compilation

iOS restricts runtime code generation (JIT), which significantly impacts performance:

| Configuration      | PPU Performance | SPU Performance | Notes                    |
|--------------------|-----------------|-----------------|--------------------------|
| Jailbroken (JIT)   | ~100%           | ~100%           | Full recompiler support  |
| Non-JB + AltStore  | ~100%           | ~100%           | JIT per session          |
| Non-JB + Debugger  | ~100%           | ~100%           | JIT while debugging      |
| Interpreter Only   | ~10%            | ~5%             | No JIT fallback          |

**Solutions:**
- Use [AltStore](https://altstore.io/) to enable JIT per app launch
- Attach Xcode debugger to grant JIT permission
- Enable Developer Mode (iOS 16+) and use debugserver
- For jailbroken devices, JIT works natively

See [Platform Caveats - JIT Restrictions](PLATFORM_CAVEATS.md#jit-compilation-restrictions) for detailed information.

### Memory Limitations

iOS enforces per-app memory limits (2-8GB depending on device). RPCS3 requires:
- PS3 virtual memory: 512MB
- Shader cache: 500MB-2GB
- Texture cache: 300MB-1GB
- JIT code cache: 200MB-500MB (if enabled)
- Qt UI: ~100MB
- System overhead: ~200MB

**Recommendations:**
- Use device with 6GB+ RAM for best experience
- Close background apps before playing
- Clear shader cache periodically
- Monitor memory in RPCS3 settings

See [Platform Caveats - Memory Limitations](PLATFORM_CAVEATS.md#memory-limitations) for details.

### Graphics: Metal via MoltenVK

iOS doesn't support Vulkan natively. RPCS3 uses **MoltenVK** to translate Vulkan API calls to Metal:

```
RPCS3 (Vulkan) → MoltenVK → Metal → Apple GPU
```

**Implications:**
- ~5-10% translation overhead
- Some Vulkan features have limited support
- Shader compilation: SPIR-V → MSL (Metal Shading Language)
- First run may have shader compilation stutter

See [Architecture - Metal Backend](ARCHITECTURE.md#metal-backend) for technical details.

## Frequently Asked Questions

**Q: Can I distribute RPCS3 on the App Store?**  
A: No. RPCS3 requires JIT compilation and is classified as an emulator, both of which violate App Store guidelines. Use sideloading methods (Xcode, AltStore, etc.).

**Q: Will RPCS3 run on my iPhone/iPad?**  
A: Minimum: iPhone 8 / iPad (6th gen) with iOS 15+. Recommended: iPhone 12 Pro / iPad Pro with 6GB+ RAM. Performance varies by device and game.

**Q: How do I enable JIT without jailbreaking?**  
A: Use AltStore's "Enable JIT" feature, or attach Xcode debugger, or use iOS 16+ Developer Mode with debugserver. See [Platform Caveats](PLATFORM_CAVEATS.md#jit-compilation-restrictions).

**Q: Where are games and saves stored?**  
A: In the app's Documents directory, accessible via Files app. You can also use iCloud Drive for backups. See [Environment Setup - Storage Management](ENVIRONMENT_SETUP.md#storage-management).

**Q: What controllers are supported?**  
A: MFi controllers (native), DualShock 4 (iOS 13+), DualSense (iOS 14.5+), Xbox controllers (iOS 13+), and touch controls. See [Environment Setup - Controllers](ENVIRONMENT_SETUP.md#controller-configuration).

**Q: Why is performance slow?**  
A: Check if JIT is enabled. Without JIT, RPCS3 uses interpreters (5-10x slower). Also ensure device isn't thermally throttling and background apps are closed.

**Q: Can I play online multiplayer?**  
A: Yes, RPCN (RPCS3 Network) works on iOS. Configure network settings in RPCS3. Some games may have connectivity issues due to iOS network restrictions.

## Contributing to iOS Port

Contributions are welcome! Areas of focus:

- **Performance**: Optimize interpreter for ARM64/NEON
- **Input**: Improve touch controls, add more controller profiles
- **UI/UX**: iOS-native UI improvements, SwiftUI integration
- **Compatibility**: Test games and report iOS-specific issues
- **Documentation**: Expand guides, add troubleshooting tips

See main [CONTRIBUTING.md](../../CONTRIBUTING.md) for guidelines.

## Support

For iOS-specific issues:
1. Check [Platform Caveats](PLATFORM_CAVEATS.md) for known issues
2. Search [RPCS3 Forums](https://forums.rpcs3.net) and [Discord](https://discord.gg/rpcs3)
3. Report bugs with detailed info (iOS version, device model, logs)

For general RPCS3 support:
- [RPCS3 Website](https://rpcs3.net)
- [Quickstart Guide](https://rpcs3.net/quickstart)
- [Compatibility Database](https://rpcs3.net/compatibility)
- [Discord Server](https://discord.gg/rpcs3)
- [Forums](https://forums.rpcs3.net)

## Resources

### Official Documentation
- [RPCS3 Wiki](https://wiki.rpcs3.net)
- [Developer Information](https://github.com/RPCS3/rpcs3/wiki/Developer-Information)
- [Coding Style](https://github.com/RPCS3/rpcs3/wiki/Coding-Style)

### iOS Development
- [Apple Developer Documentation](https://developer.apple.com/documentation/)
- [iOS App Programming Guide](https://developer.apple.com/library/archive/documentation/iPhone/Conceptual/iPhoneOSProgrammingGuide/)
- [Metal Programming Guide](https://developer.apple.com/documentation/metal)
- [Xcode Instruments](https://developer.apple.com/documentation/instruments)

### Related Projects
- [MoltenVK](https://github.com/KhronosGroup/MoltenVK) - Vulkan to Metal translation
- [Qt for iOS](https://doc.qt.io/qt-6/ios.html) - Qt framework on iOS
- [AltStore](https://altstore.io/) - Sideloading and JIT enablement
- [SDL3](https://github.com/libsdl-org/SDL) - Input handling

## License

RPCS3 is licensed under GPLv2. See [LICENSE](../../LICENSE) for details.

---

**Last Updated:** 2025-10-16  
**Maintained By:** RPCS3 Team  
**iOS Port Status:** Experimental / Community Supported
