# iOS Environment Setup Guide

Complete guide for configuring your development environment to build and run RPCS3 on iOS.

## Table of Contents
- [Initial Setup](#initial-setup)
- [Project Configuration](#project-configuration)
- [Firmware Installation](#firmware-installation)
- [Storage Management](#storage-management)
- [Controller Configuration](#controller-configuration)
- [Network Configuration](#network-configuration)
- [Performance Optimization](#performance-optimization)

## Initial Setup

### Clone the Repository

```bash
# Clone with submodules
git clone --recurse-submodules https://github.com/RPCS3/rpcs3.git
cd rpcs3

# If you forgot --recurse-submodules
git submodule update --init --recursive
```

### iOS-Specific CMake Configuration

Create a CMake toolchain file for iOS (`ios.toolchain.cmake`):

```cmake
# ios.toolchain.cmake
set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_SYSTEM_VERSION 15.0)
set(CMAKE_OSX_DEPLOYMENT_TARGET 15.0 CACHE STRING "Minimum iOS version")
set(CMAKE_OSX_ARCHITECTURES arm64)

# Xcode configuration
set(CMAKE_XCODE_ATTRIBUTE_ONLY_ACTIVE_ARCH NO)
set(CMAKE_XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET 15.0)
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "iPhone Developer")
set(CMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM "YOUR_TEAM_ID")

# Enable bitcode (optional, may increase build time)
set(CMAKE_XCODE_ATTRIBUTE_ENABLE_BITCODE NO)

# Metal support
set(CMAKE_XCODE_ATTRIBUTE_MTL_ENABLE_DEBUG_INFO INCLUDE_SOURCE)
```

### Generate Xcode Project

```bash
# Set Qt6 path
export Qt6_ROOT="$HOME/Qt/6.10.0/ios"

# Configure CMake for iOS
cmake -B build-ios \
    -G Xcode \
    -DCMAKE_TOOLCHAIN_FILE=ios.toolchain.cmake \
    -DCMAKE_SYSTEM_NAME=iOS \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DQt6_ROOT="$Qt6_ROOT" \
    -DUSE_VULKAN=ON \
    -DUSE_SYSTEM_MVK=OFF \
    -DUSE_SDL=ON \
    -DUSE_FAUDIO=ON \
    -DUSE_DISCORD_RPC=OFF \
    -DUSE_LIBEVDEV=OFF \
    -DUSE_NATIVE_INSTRUCTIONS=OFF

# Open in Xcode
open build-ios/rpcs3.xcodeproj
```

### Alternative: Command-Line Build

```bash
# Build from command line
cmake --build build-ios --config Release -- -sdk iphoneos
```

## Project Configuration

### Info.plist Configuration

RPCS3 requires specific Info.plist entries for iOS:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- App Identity -->
    <key>CFBundleExecutable</key>
    <string>rpcs3</string>
    <key>CFBundleIdentifier</key>
    <string>com.yourcompany.rpcs3</string>
    <key>CFBundleName</key>
    <string>RPCS3</string>
    <key>CFBundleDisplayName</key>
    <string>RPCS3</string>
    <key>CFBundleVersion</key>
    <string>1.0.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    
    <!-- iOS-specific -->
    <key>LSRequiresIPhoneOS</key>
    <true/>
    <key>UIRequiresFullScreen</key>
    <true/>
    
    <!-- Device Capabilities -->
    <key>UIRequiredDeviceCapabilities</key>
    <array>
        <string>arm64</string>
        <string>metal</string>
        <string>gamekit</string>
    </array>
    
    <!-- Supported Orientations -->
    <key>UISupportedInterfaceOrientations</key>
    <array>
        <string>UIInterfaceOrientationLandscapeLeft</string>
        <string>UIInterfaceOrientationLandscapeRight</string>
    </array>
    
    <!-- iPad Orientations -->
    <key>UISupportedInterfaceOrientations~ipad</key>
    <array>
        <string>UIInterfaceOrientationLandscapeLeft</string>
        <string>UIInterfaceOrientationLandscapeRight</string>
        <string>UIInterfaceOrientationPortrait</string>
        <string>UIInterfaceOrientationPortraitUpsideDown</string>
    </array>
    
    <!-- File Access -->
    <key>UISupportsDocumentBrowser</key>
    <true/>
    <key>UIFileSharingEnabled</key>
    <true/>
    <key>LSSupportsOpeningDocumentsInPlace</key>
    <true/>
    
    <!-- Supported File Types -->
    <key>UTExportedTypeDeclarations</key>
    <array>
        <dict>
            <key>UTTypeIdentifier</key>
            <string>com.sony.ps3.pkg</string>
            <key>UTTypeDescription</key>
            <string>PlayStation 3 Package</string>
            <key>UTTypeConformsTo</key>
            <array>
                <string>public.data</string>
            </array>
            <key>UTTypeTagSpecification</key>
            <dict>
                <key>public.filename-extension</key>
                <array>
                    <string>pkg</string>
                </array>
            </dict>
        </dict>
    </array>
    
    <!-- Privacy Strings -->
    <key>NSPhotoLibraryUsageDescription</key>
    <string>RPCS3 needs access to photo library to import game saves and screenshots</string>
    <key>NSLocalNetworkUsageDescription</key>
    <string>RPCS3 uses local network for RPCN online features</string>
    <key>NSMicrophoneUsageDescription</key>
    <string>RPCS3 needs microphone access for games with voice chat</string>
    
    <!-- Background Modes (if needed) -->
    <key>UIBackgroundModes</key>
    <array>
        <string>audio</string>
    </array>
    
    <!-- Metal -->
    <key>UIApplicationSupportsIndirectInputEvents</key>
    <true/>
    
    <!-- Scene Configuration (iOS 13+) -->
    <key>UIApplicationSceneManifest</key>
    <dict>
        <key>UIApplicationSupportsMultipleScenes</key>
        <false/>
        <key>UISceneConfigurations</key>
        <dict>
            <key>UIWindowSceneSessionRoleApplication</key>
            <array>
                <dict>
                    <key>UISceneConfigurationName</key>
                    <string>Default Configuration</string>
                    <key>UISceneDelegateClassName</key>
                    <string>SceneDelegate</string>
                </dict>
            </array>
        </dict>
    </dict>
</dict>
</plist>
```

## Firmware Installation

### Required Firmware Files

RPCS3 requires official PS3 firmware to run games. On iOS:

1. **Download PS3 Firmware**
   - Visit [PlayStation's official site](https://www.playstation.com/support/hardware/ps3/system-software/)
   - Download the latest PS3 firmware (PS3UPDAT.PUP)

2. **Transfer Firmware to Device**

   **Method 1: Via Files App (iOS 11+)**
   ```
   - Save PS3UPDAT.PUP to iCloud Drive or local Files
   - Open RPCS3 on iOS
   - Navigate to: Tools > Install Firmware
   - Select the firmware file from Files picker
   ```

   **Method 2: Via iTunes/Finder File Sharing**
   ```
   - Connect iOS device to Mac
   - Open Finder (macOS Catalina+) or iTunes
   - Select your device
   - Go to "Files" section
   - Drag PS3UPDAT.PUP to RPCS3's documents
   ```

   **Method 3: Via AirDrop**
   ```
   - AirDrop PS3UPDAT.PUP from Mac to iOS device
   - Open with RPCS3
   ```

3. **Install Firmware in RPCS3**
   ```
   - Launch RPCS3
   - Go to File > Install Firmware
   - Select PS3UPDAT.PUP
   - Wait for installation (may take 5-10 minutes)
   - Restart RPCS3
   ```

### Verify Installation

After installation, you should see firmware files in:
```
/var/mobile/Containers/Data/Application/[APP_ID]/Documents/dev_flash/
```

Check RPCS3 logs for confirmation:
```
Successfully installed PS3 firmware version X.XX
```

## Storage Management

### iOS App Sandbox Structure

RPCS3 on iOS uses the following directory structure:

```
Application Bundle/
├── rpcs3.app                    # Application executable
└── Frameworks/                  # Shared libraries

Documents/                       # User-accessible via Files app
├── dev_flash/                   # Firmware files
├── dev_hdd0/                    # Virtual HDD
│   ├── game/                    # Installed games
│   ├── savedata/                # Game saves
│   └── home/                    # User data
├── games/                       # Game shortcuts
├── config/                      # Configuration files
└── cache/                       # Temporary cache

Library/
├── Caches/                      # Shader cache, temp files
│   └── shaders/
└── Preferences/                 # App preferences
```

### Managing Storage

#### Check Available Space

```bash
# Via RPCS3 interface:
# Settings > System > Storage Info

# Shows:
# - Total app storage used
# - Available device space
# - Breakdown by category (games, saves, cache, etc.)
```

#### Clear Cache

To free up space without losing saves:

1. Open RPCS3
2. Go to Settings > Data Management
3. Select "Clear Shader Cache" (safe to delete, will regenerate)
4. Select "Clear Temporary Files"

#### Backup and Restore

**Backup Save Data:**
```
1. Open Files app
2. Navigate to RPCS3 > dev_hdd0 > savedata
3. Select save folders
4. Share to iCloud Drive, AirDrop, or external storage
```

**Restore Save Data:**
```
1. Copy save folders to Files app
2. In RPCS3: Tools > File Manager
3. Navigate to dev_hdd0/savedata
4. Import save folders
```

### External Storage Support

iOS 13+ supports external drives:

1. **Connect USB/SD Card** (via Lightning/USB-C adapter)
2. **In RPCS3:**
   ```
   - Go to Configuration > System > Storage Locations
   - Select "Use External Storage"
   - Choose mounted drive in Files picker
   ```

**Note**: Game files must remain on external storage during play.

### iCloud Drive Integration

Enable iCloud backup for saves:

1. **Enable iCloud for RPCS3**
   ```
   Settings > [Your Name] > iCloud > RPCS3
   Toggle on
   ```

2. **Configure in RPCS3**
   ```
   Settings > Data Management > iCloud Sync
   Select folders to sync:
   - [ ] Save Data (recommended)
   - [ ] Configuration
   - [ ] Captures/Screenshots
   ```

**Warning**: Don't sync game files (too large for iCloud).

## Controller Configuration

### Supported Controllers

RPCS3 on iOS supports:
- **MFi (Made for iPhone) Controllers**: Full support
- **PlayStation DualShock 4**: Via Bluetooth (iOS 13+)
- **PlayStation DualSense**: Via Bluetooth (iOS 14.5+)
- **Xbox Wireless Controllers**: Via Bluetooth (iOS 13+)
- **Touch Controls**: Virtual gamepad overlay

### Connecting Controllers

#### Bluetooth Controllers

1. **Put controller in pairing mode:**
   - **DS4**: Hold Share + PS button until light bar flashes
   - **DualSense**: Hold Create + PS button until light flashes
   - **Xbox**: Hold pairing button until Xbox button flashes

2. **On iOS:**
   ```
   Settings > Bluetooth
   Select controller when it appears
   ```

3. **In RPCS3:**
   ```
   Settings > Pads > Configure
   Select your controller from dropdown
   Map buttons as needed
   ```

#### Wired Controllers

Connect via Lightning/USB-C adapter:
```
Controller -> Lightning/USB-C Cable -> iOS Device
```

RPCS3 will auto-detect wired controllers.

### Touch Controls

Enable virtual gamepad overlay:

```
RPCS3 Settings > Input > Touch Controls
- Enable Virtual Gamepad: On
- Opacity: 50-70% (adjust to preference)
- Layout: Select from presets (DS3, Compact, Extended)
- Haptic Feedback: On/Off
```

**Customize Layout:**
```
Settings > Input > Edit Touch Layout
- Drag buttons to reposition
- Resize with pinch gesture
- Save as custom profile
```

### Controller Profiles

Create per-game controller configs:

```
1. Right-click game in list
2. Configure > Pads
3. Adjust settings (dead zones, vibration, etc.)
4. Save as game-specific profile
```

## Network Configuration

### RPCN Setup (Online Features)

1. **Create RPCN Account**
   ```
   Settings > Network > RPCN > Create Account
   Enter username and password
   ```

2. **Configure Network Settings**
   ```
   Settings > Network
   - Network Status: Connected
   - IP Address: Automatic
   - DNS: Automatic
   - PSN Status: RPCN
   ```

3. **Test Connection**
   ```
   Settings > Network > Test Connection
   Should show: "Connected to RPCN"
   ```

### Port Forwarding (Optional)

For better connectivity, forward these ports on your router:
- **TCP**: 3658 (RPCN)
- **UDP**: 3659 (RPCN voice)

### VPN Considerations

If using VPN on iOS:
- Some VPNs may interfere with RPCN
- Create VPN exception for RPCS3 if issues occur
- Settings > VPN > Split Tunneling > Exclude RPCS3

## Performance Optimization

### Graphics Settings

For best performance on iOS:

```
Settings > GPU
- Renderer: Vulkan (via MoltenVK)
- Resolution Scale: 100% (720p)
- Anisotropic Filter: Auto
- Framelimit: 60 FPS (or Off for unlimited)
- VSync: Off (reduces input lag)
- Write Color Buffers: On (required for most games)
```

**For iPad Pro / High-end devices:**
```
- Resolution Scale: 150-200%
- Anisotropic Filter: 16x
```

**For iPhone / Mid-range devices:**
```
- Resolution Scale: 100%
- Anisotropic Filter: 4x or Auto
```

### CPU Settings

```
Settings > CPU
- PPU Decoder: Recompiler (LLVM) [if JIT enabled]
- SPU Decoder: Recompiler (LLVM) [if JIT enabled]
- Thread Scheduler: Auto
- SPU Threads: Auto
```

**If JIT unavailable:**
```
- PPU Decoder: Interpreter (Fast)
- SPU Decoder: Interpreter (Fast)
```

### Audio Settings

```
Settings > Audio
- Audio Backend: FAudio (best iOS compatibility)
- Audio Buffer Duration: 100ms (lower = less latency)
- Enable Time Stretching: On (reduces audio crackling)
```

### Memory Management

```
Settings > Advanced > System
- Max CPU Preempt Count: 1000 (higher = better multitasking)
- Firmware Cache: On (faster game loading)
```

### Shader Compilation

```
Settings > GPU > Shader Compilation
- Shader Mode: Async (recommended)
- Shader Precision: Auto
- Async Shader Recompiler: On
```

**Note**: First launch will compile shaders (stuttering is normal initially).

### Battery Optimization

For longer battery life:

```
- Enable Low Power Mode in iOS Settings
- RPCS3 Settings > Advanced > Lower background priority
- Reduce Resolution Scale to 100%
- Set Framelimit to 30 FPS for less demanding games
```

### Thermal Management

iOS devices may throttle under heavy load:

- Use a cooling fan or case with ventilation
- Take breaks during long sessions
- Reduce settings if device gets hot
- Monitor temperature in RPCS3 debug overlay

## Troubleshooting

### App Won't Launch
- Verify code signing is valid
- Check Developer Mode is enabled (iOS 16+)
- Re-enable JIT via AltStore or debugger

### Low Performance
- Ensure Low Power Mode is disabled during play
- Close background apps
- Clear shader cache and rebuild
- Reduce graphics settings

### Controller Not Detected
- Re-pair Bluetooth controller
- Check iOS Settings > Bluetooth shows "Connected"
- Try wired connection if available
- Restart RPCS3

### Games Won't Install
- Verify sufficient storage space
- Check firmware is properly installed
- Ensure game files aren't corrupted
- Try reinstalling from different source

## Next Steps

- Review [DEBUGGING.md](DEBUGGING.md) for debugging tools
- Check [PLATFORM_CAVEATS.md](PLATFORM_CAVEATS.md) for known limitations
- See [ARCHITECTURE.md](ARCHITECTURE.md) for technical details
