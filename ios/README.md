# iOS Platform Abstraction Layer

This directory contains the iOS platform abstraction layer for RPCS3, providing iOS-specific functionality for filesystem paths, threading primitives, timers, atomics, networking, power monitoring, and system information.

## Structure

```
ios/
├── platform_detect.h      # iOS platform detection macros
├── util/
│   ├── platform_ios.h    # Platform abstraction API declarations
│   └── platform_ios.mm   # Platform abstraction implementation (Objective-C++)
└── README.md            # This file
```

## Features

### Filesystem Paths
- **Documents Directory**: Primary location for user data and game saves
- **Cache Directory**: Temporary and cache data
- **Temp Directory**: System temporary directory
- **Resources Directory**: Application bundle resources
- **Library Directory**: Application library directory
- **Bundle Directory**: Application bundle path
- **Executable Path**: Absolute path to the app executable

### System Information
- iOS version detection (major.minor.patch)
- Device model identifier (e.g., "iPhone15,2")
- Device name (user-friendly name)
- Processor count
- Physical memory size
- iPad detection
- Simulator detection

### Power Monitoring
- Low power mode detection
- Battery level (0.0 to 1.0)
- Charging state detection
- Battery state (Unknown, Unplugged, Charging, Full)
- Low power mode change notifications

### Background Task Management
- Begin/end background tasks for extended execution
- Background state detection
- Extended background time requests

### Threading Utilities
- Quality of Service (QoS) class assignment
  - UserInteractive: Highest priority for UI work
  - UserInitiated: High priority for user-initiated work
  - Default: Default priority
  - Utility: Lower priority for utility work
  - Background: Lowest priority for background work
- Thread naming for debugging

### Notification Center Integration
- Local notification posting
- Notification permission management
- Permission status checks

### Timer Utilities
- High-precision nanosecond timing (using mach_absolute_time)
- System uptime in seconds

## Usage

### Detection

Include the platform detection header:
```cpp
#include "ios/platform_detect.h"

#if RPCS3_IOS
    // iOS-specific code
#endif
```

### API Access

Include the platform API header:
```cpp
#include "ios/util/platform_ios.h"

// Filesystem
std::string documents = platform_ios::filesystem::get_documents_dir();
std::string cache = platform_ios::filesystem::get_cache_dir();

// System info
std::string ios_version = platform_ios::system::get_ios_version();
std::string device_model = platform_ios::system::get_device_model();
int cores = platform_ios::system::get_processor_count();

// Power monitoring
bool low_power = platform_ios::power::is_low_power_mode_enabled();
float battery = platform_ios::power::get_battery_level();

// Background tasks
uint32_t task_id = platform_ios::background::begin_background_task("MyTask");
// ... do work ...
platform_ios::background::end_background_task(task_id);

// Threading
platform_ios::threading::set_thread_qos_class(
    platform_ios::threading::QoSClass::UserInteractive
);
platform_ios::threading::set_thread_name("MyThread");

// Timers
uint64_t ns = platform_ios::timers::get_nanoseconds();
double uptime = platform_ios::timers::get_uptime();
```

## Integration Points

The iOS platform abstraction is integrated into the following areas:

1. **File.cpp**: iOS-specific filesystem paths are used in `fs::get_config_dir()`, `fs::get_cache_dir()`, `fs::get_temp_dir()`, `fs::get_executable_path()`, and `fs::get_executable_dir()`

2. **sysinfo.cpp**: iOS system information is reported through `utils::get_OS_version()`

3. **CMakeLists.txt**: iOS-specific source files are conditionally compiled when building for iOS

## Build Configuration

To enable iOS platform abstraction during build:

```cmake
# In rpcs3/Emu/CMakeLists.txt
if(CMAKE_SYSTEM_NAME STREQUAL "iOS" OR IOS)
    target_sources(rpcs3_emu PRIVATE
        ../../ios/util/platform_ios.mm
    )
    target_compile_definitions(rpcs3_emu PRIVATE IOS_PLATFORM=1)
endif()
```

## Dependencies

The iOS platform abstraction requires:
- **Foundation Framework**: Core Objective-C classes
- **UIKit Framework**: iOS UI and application lifecycle
- **UserNotifications Framework**: Local notification support
- **mach**: High-precision timing APIs

## Notes

- All Objective-C++ implementation is contained in `.mm` files
- The C++ API is pure C++ for easy integration with the rest of RPCS3
- Thread-safe design with proper memory management
- Compatible with iOS 13.0 and later (adjust deployment target as needed)
- Provides feature parity with Android, macOS, and Windows platforms

## Future Enhancements

Potential areas for expansion:
- Metal rendering integration
- Touch input handling
- iOS-specific audio backends
- Game Center integration
- iCloud save synchronization
- Haptic feedback support
- PencilKit for debugging overlays
