# iOS Filesystem & Sandbox Management

This document describes the iOS-specific filesystem and sandbox management implementation for RPCS3.

## Overview

iOS apps run in a sandboxed environment with restricted filesystem access. This implementation provides:

1. **iOS-specific path definitions** within the app sandbox
2. **UIDocumentPicker integration** for importing/exporting files
3. **Files app integration** for user-friendly file management
4. **iTunes File Sharing support** (when enabled in Info.plist)
5. **VFS layer sandbox compliance** with proper permission handling

## Directory Structure

The implementation uses standard iOS app directories:

### Application Support (`~/Library/Application Support/rpcs3/`)
- **Purpose**: Configuration files, persistent settings, and emulator state
- **Mapped to**: `fs::get_config_dir()`
- **Contents**:
  - `config/` - User configuration files
  - `dev_hdd0/` - Emulated PS3 hard drive
  - `dev_flash/` - System firmware
  - `patches/` - Game patches
  - `savestates/` - Save states

### Caches (`~/Library/Caches/rpcs3/`)
- **Purpose**: Temporary data that can be recreated
- **Mapped to**: `fs::get_cache_dir()`
- **Contents**:
  - `shaderlog/` - Shader cache
  - `spu_progs/` - SPU programs cache
  - `ppu_progs/` - PPU programs cache

### Documents (`~/Documents/rpcs3/`)
- **Purpose**: User-visible files accessible via Files app
- **Mapped to**: `ios_filesystem::get_documents_dir()`
- **Contents**:
  - `games/` - Game files (PKG, ISO, etc.)
  - `firmware/` - PS3 firmware files (PUP)
  - `exports/` - Exported save data

### Temporary (`~/tmp/rpcs3/`)
- **Purpose**: Temporary files cleared by the system
- **Mapped to**: `fs::get_temp_dir()`

## File Import/Export

### Importing Files

Users can import firmware and game files using UIDocumentPicker:

```cpp
std::string imported_path = ios_filesystem::import_file_with_picker("public.data");
if (!imported_path.empty())
{
    // File was successfully imported to Documents directory
    sys_log.notice("Imported file: %s", imported_path);
}
```

### Exporting Files

Users can export save data and other files:

```cpp
bool success = ios_filesystem::export_file_with_picker(
    source_path,
    "my_save.dat"
);
```

## VFS Integration

The `ios_sandbox_device` class wraps filesystem operations to ensure sandbox compliance:

- Automatically checks path accessibility
- Requests user permission for external paths
- Handles security-scoped resources
- Maintains compatibility with existing VFS expectations

## Usage

### Initialization

The iOS filesystem is initialized early in `run_rpcs3()`:

```cpp
#if defined(__APPLE__) && TARGET_OS_IPHONE
ios_filesystem::initialize_paths();
ios_vfs::initialize_ios_vfs();
#endif
```

### Accessing Paths

Use standard RPCS3 filesystem functions:

```cpp
std::string config_dir = fs::get_config_dir();
std::string cache_dir = fs::get_cache_dir();
std::string docs_dir = ios_filesystem::get_documents_dir();
```

## iTunes File Sharing

To enable iTunes File Sharing, add to `Info.plist`:

```xml
<key>UIFileSharingEnabled</key>
<true/>
<key>LSSupportsOpeningDocumentsInPlace</key>
<true/>
```

This allows users to access the Documents directory via iTunes/Finder.

## Security-Scoped Resources

When importing files from outside the app sandbox:

```cpp
if (ios_filesystem::start_accessing_security_scoped_resource(path))
{
    // Perform file operations
    ios_filesystem::stop_accessing_security_scoped_resource(path);
}
```

## Implementation Files

- `Utilities/IOSFilesystem.h/mm` - iOS filesystem helpers and UIDocumentPicker integration
- `Utilities/File.cpp` - iOS path definitions
- `rpcs3/Emu/IOSVFSDevice.h/mm` - iOS-aware VFS device implementation

## Future Enhancements

1. **Persistent Directory Bookmarks**: Store user-selected directory access permissions across app launches
2. **iCloud Drive Integration**: Optional sync of save data and configuration
3. **Background Asset Downloads**: Download firmware/updates in the background
4. **Share Sheet Integration**: Export save data via iOS Share Sheet
5. **App Extensions**: Document provider extension for better Files app integration

## Notes

- All paths end with `/` for consistency with RPCS3 conventions
- The Documents directory is the only directory visible in the Files app by default
- Temporary files in the tmp directory may be purged by iOS at any time
- Cache directory size is monitored by iOS and may be cleared under storage pressure
