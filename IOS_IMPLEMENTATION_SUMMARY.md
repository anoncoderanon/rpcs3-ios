# iOS Filesystem & Sandbox Management - Implementation Summary

This document provides a comprehensive overview of the iOS filesystem and sandbox management implementation for RPCS3.

## Files Created/Modified

### New Files

1. **Utilities/IOSFilesystem.h**
   - Header file for iOS filesystem helpers
   - Declares functions for path initialization, document picker, and security-scoped resources

2. **Utilities/IOSFilesystem.mm**
   - Objective-C++ implementation
   - Initializes iOS-specific paths (Application Support, Caches, Documents, Temporary)
   - Implements UIDocumentPicker integration for import/export
   - Handles security-scoped resource access

3. **rpcs3/Emu/IOSVFSDevice.h**
   - Header for iOS-aware VFS device
   - Declares `ios_sandbox_device` class that wraps filesystem operations

4. **rpcs3/Emu/IOSVFSDevice.mm**
   - Objective-C++ implementation of VFS device
   - Ensures sandbox compliance for all filesystem operations
   - Manages accessible path tracking

5. **docs/IOS_FILESYSTEM.md**
   - Documentation for iOS filesystem implementation
   - Usage guidelines and directory structure

### Modified Files

1. **Utilities/File.h**
   - Added declarations for iOS path globals:
     - `g_ios_app_support_dir`
     - `g_ios_cache_dir`
     - `g_ios_documents_dir`
     - `g_ios_temp_dir`

2. **Utilities/File.cpp**
   - Added iOS-specific path definitions
   - Modified `fs::get_config_dir()` to return iOS Application Support directory on iOS
   - Modified `fs::get_cache_dir()` to return iOS Caches directory on iOS
   - Modified `fs::get_temp_dir()` to return iOS temporary directory on iOS
   - All iOS code is guarded with `#if defined(__APPLE__) && TARGET_OS_IPHONE`

3. **rpcs3/rpcs3.cpp**
   - Added iOS filesystem initialization in `run_rpcs3()`:
     ```cpp
     #if defined(__APPLE__) && TARGET_OS_IPHONE
     ios_filesystem::initialize_paths();
     ios_vfs::initialize_ios_vfs();
     #endif
     ```
   - Added includes for iOS headers

4. **rpcs3/Emu/CMakeLists.txt**
   - Added conditional compilation for iOS-specific source files
   - Compiles `.mm` files only when building for iOS

## Architecture

### Directory Mapping

| RPCS3 Function | macOS (Desktop) | iOS (Mobile) |
|---------------|-----------------|--------------|
| `fs::get_config_dir()` | `~/Library/Application Support/rpcs3/` | `[App]/Library/Application Support/rpcs3/` |
| `fs::get_cache_dir()` | `~/Library/Caches/rpcs3/` | `[App]/Library/Caches/rpcs3/` |
| `fs::get_temp_dir()` | `$TMPDIR` or cache dir | `[App]/tmp/rpcs3/` |
| `ios_filesystem::get_documents_dir()` | N/A | `[App]/Documents/rpcs3/` |

Where `[App]` represents the iOS app sandbox container.

### Filesystem Hierarchy (iOS)

```
[App Sandbox]/
├── Library/
│   ├── Application Support/
│   │   └── rpcs3/
│   │       ├── config/          # User configuration
│   │       ├── dev_hdd0/        # Emulated PS3 HDD
│   │       ├── dev_flash/       # System firmware
│   │       ├── patches/         # Game patches
│   │       └── savestates/      # Save states
│   └── Caches/
│       └── rpcs3/
│           ├── shaderlog/       # Shader cache
│           ├── spu_progs/       # SPU cache
│           └── ppu_progs/       # PPU cache
├── Documents/
│   └── rpcs3/                   # User-accessible (Files app)
│       ├── games/               # Game files
│       ├── firmware/            # Firmware files
│       └── exports/             # Exported data
└── tmp/
    └── rpcs3/                   # Temporary files
```

## Key Features

### 1. Path Initialization
- Automatically creates required directories on first launch
- Handles directory creation errors gracefully
- Ensures all paths end with `/` for consistency

### 2. Document Picker Integration
- **Import**: Copy files from any location to app's Documents directory
- **Export**: Allow users to save files to any location
- Handles security-scoped resource access automatically
- Main-thread dispatch for UI presentation

### 3. VFS Sandbox Compliance
- `ios_sandbox_device` wraps all filesystem operations
- Tracks accessible paths
- Automatically denies access to unauthorized paths
- Compatible with existing RPCS3 VFS expectations

### 4. Security-Scoped Resources
- Manages bookmark tokens for external file access
- Automatically starts/stops resource access
- Thread-safe token management

## Platform Detection

All iOS-specific code is conditionally compiled using:
```cpp
#if defined(__APPLE__) && TARGET_OS_IPHONE
// iOS-specific code
#endif
```

This ensures the code:
- Compiles on iOS devices and simulators
- Does not affect macOS builds
- Does not affect Windows/Linux builds

## Build Integration

### CMake Configuration
- iOS-specific `.mm` files are compiled only when `CMAKE_SYSTEM_NAME` is `"iOS"`
- Automatically links required frameworks (Foundation, UIKit, UniformTypeIdentifiers)
- No changes required for non-iOS platforms

## Usage Examples

### Initialize on Startup
```cpp
// In run_rpcs3()
#if defined(__APPLE__) && TARGET_OS_IPHONE
ios_filesystem::initialize_paths();
ios_vfs::initialize_ios_vfs();
#endif
```

### Import a File
```cpp
#if defined(__APPLE__) && TARGET_OS_IPHONE
std::string path = ios_filesystem::import_file_with_picker("public.data");
if (!path.empty()) {
    // File imported successfully
    load_firmware(path);
}
#endif
```

### Export a File
```cpp
#if defined(__APPLE__) && TARGET_OS_IPHONE
bool success = ios_filesystem::export_file_with_picker(
    savestate_path,
    "save.rpcs3"
);
#endif
```

## Future Enhancements

1. **Persistent Bookmarks**: Store user-granted directory access across app launches using `NSData` bookmarks
2. **iCloud Integration**: Optional sync of configuration and save data
3. **Share Sheet**: Native iOS sharing for save data export
4. **Background Downloads**: Asset and firmware downloads via `URLSession`
5. **Document Provider Extension**: Better Files app integration

## Testing Recommendations

1. **Sandbox Verification**: Ensure all file operations stay within sandbox
2. **Permission Handling**: Test document picker cancellation and errors
3. **Path Consistency**: Verify all paths end with `/`
4. **VFS Compatibility**: Test with existing games and configurations
5. **Memory Management**: Verify no memory leaks in Objective-C++ code

## Notes

- All paths are automatically created on initialization
- The Documents directory is visible in the Files app
- Cache and temporary directories may be purged by iOS
- Security-scoped resources must be explicitly stopped after use
- Main thread is required for UI operations (document picker)

## Compatibility

- **Minimum iOS Version**: iOS 14.0 (required for UniformTypeIdentifiers framework)
- **Tested Platforms**: iOS Simulator (arm64), iOS Device (arm64)
- **Backward Compatibility**: Does not affect macOS, Windows, or Linux builds

## Author Notes

This implementation follows iOS best practices:
- Uses standard Apple directories (Application Support, Caches, Documents)
- Respects sandbox constraints
- Integrates with system UI (UIDocumentPicker)
- Provides user-friendly file management
- Maintains compatibility with existing RPCS3 codebase
