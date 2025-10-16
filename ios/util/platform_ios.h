#pragma once

#include <string>
#include <cstdint>

// iOS platform abstraction layer
// Provides iOS-specific functionality for filesystem, threading, timers, power, and system info

namespace platform_ios
{
    // Filesystem paths
    namespace filesystem
    {
        // Get the application's document directory (for user data and game saves)
        std::string get_documents_dir();
        
        // Get the application's cache directory (for temporary and cache data)
        std::string get_cache_dir();
        
        // Get the application's temporary directory
        std::string get_temp_dir();
        
        // Get the application bundle's resources directory
        std::string get_resources_dir();
        
        // Get the application's library directory
        std::string get_library_dir();
        
        // Get the absolute path to the application executable
        std::string get_executable_path();
        
        // Get the application bundle directory
        std::string get_bundle_dir();
    }
    
    // System information
    namespace system
    {
        // Get iOS version (major.minor.patch as string)
        std::string get_ios_version();
        
        // Get device model identifier (e.g., "iPhone15,2")
        std::string get_device_model();
        
        // Get device name (e.g., "iPhone 14 Pro")
        std::string get_device_name();
        
        // Get number of processor cores
        int get_processor_count();
        
        // Get total physical memory in bytes
        uint64_t get_physical_memory();
        
        // Check if running on iPad
        bool is_ipad();
        
        // Check if running in simulator
        bool is_simulator();
    }
    
    // Power monitoring
    namespace power
    {
        // Check if low power mode is enabled
        bool is_low_power_mode_enabled();
        
        // Get battery level (0.0 to 1.0, -1.0 if not available)
        float get_battery_level();
        
        // Check if device is plugged in
        bool is_plugged_in();
        
        // Battery state
        enum class BatteryState
        {
            Unknown,
            Unplugged,
            Charging,
            Full
        };
        
        // Get current battery state
        BatteryState get_battery_state();
        
        // Register callback for low power mode changes
        // Returns a handle that can be used to unregister
        void* register_low_power_mode_observer(void (*callback)(bool enabled));
        
        // Unregister low power mode observer
        void unregister_low_power_mode_observer(void* handle);
    }
    
    // Background task management
    namespace background
    {
        // Begin a background task (returns task identifier)
        // Should be called before starting time-critical work that needs to continue briefly in background
        uint32_t begin_background_task(const char* name);
        
        // End a background task
        void end_background_task(uint32_t task_id);
        
        // Check if app is running in background
        bool is_background();
        
        // Request extended background execution time
        // Returns true if request was granted
        bool request_extended_background_time();
    }
    
    // Threading utilities (iOS-specific optimizations)
    namespace threading
    {
        // Set thread Quality of Service (QoS) class
        enum class QoSClass
        {
            UserInteractive,    // Highest priority for UI work
            UserInitiated,      // High priority for user-initiated work
            Default,            // Default priority
            Utility,            // Lower priority for utility work
            Background          // Lowest priority for background work
        };
        
        // Set QoS class for current thread
        void set_thread_qos_class(QoSClass qos);
        
        // Set thread name (for debugging)
        void set_thread_name(const char* name);
    }
    
    // Notification center integration
    namespace notifications
    {
        // Post a local notification
        void post_local_notification(const char* title, const char* body);
        
        // Request notification permissions
        void request_notification_permission();
        
        // Check if notification permissions are granted
        bool has_notification_permission();
    }
    
    // Timer utilities
    namespace timers
    {
        // High-precision timer using iOS APIs
        // Returns nanoseconds since an arbitrary point in time
        uint64_t get_nanoseconds();
        
        // Get system uptime in seconds
        double get_uptime();
    }
}
