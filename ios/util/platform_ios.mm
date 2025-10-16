#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#import <sys/sysctl.h>
#import <mach/mach.h>
#import <mach/mach_time.h>

#include "platform_ios.h"

#include <dispatch/dispatch.h>

namespace platform_ios
{
    namespace
    {
        std::string nsstring_to_std(NSString* str)
        {
            if (!str)
            {
                return {};
            }
            return std::string([str UTF8String]);
        }
    }
    
    namespace filesystem
    {
        static std::string get_directory(NSSearchPathDirectory directory)
        {
            NSArray<NSURL*>* urls = [[NSFileManager defaultManager] URLsForDirectory:directory inDomains:NSUserDomainMask];
            if (urls.count == 0)
            {
                return {};
            }
            return nsstring_to_std([[urls firstObject] path]);
        }
        
        std::string get_documents_dir()
        {
            std::string path = get_directory(NSDocumentDirectory);
            if (!path.empty() && !path.ends_with("/"))
            {
                path += "/";
            }
            return path;
        }
        
        std::string get_cache_dir()
        {
            std::string path = get_directory(NSCachesDirectory);
            if (!path.empty() && !path.ends_with("/"))
            {
                path += "/";
            }
            return path;
        }
        
        std::string get_temp_dir()
        {
            NSString* tempPath = NSTemporaryDirectory();
            if (!tempPath)
            {
                return {};
            }
            std::string path = nsstring_to_std(tempPath);
            if (!path.empty() && !path.ends_with("/"))
            {
                path += "/";
            }
            return path;
        }
        
        std::string get_resources_dir()
        {
            return nsstring_to_std([[NSBundle mainBundle] resourcePath]);
        }
        
        std::string get_library_dir()
        {
            std::string path = get_directory(NSLibraryDirectory);
            if (!path.empty() && !path.ends_with("/"))
            {
                path += "/";
            }
            return path;
        }
        
        std::string get_executable_path()
        {
            return nsstring_to_std([[NSBundle mainBundle] executablePath]);
        }
        
        std::string get_bundle_dir()
        {
            std::string path = nsstring_to_std([[NSBundle mainBundle] bundlePath]);
            if (!path.empty() && !path.ends_with("/"))
            {
                path += "/";
            }
            return path;
        }
    }
    
    namespace system
    {
        std::string get_ios_version()
        {
            NSOperatingSystemVersion version = [[NSProcessInfo processInfo] operatingSystemVersion];
            return std::to_string(version.majorVersion) + "." + std::to_string(version.minorVersion) + "." + std::to_string(version.patchVersion);
        }
        
        std::string get_device_model()
        {
            size_t size = 0;
            sysctlbyname("hw.machine", nullptr, &size, nullptr, 0);
            if (size == 0)
            {
                return {};
            }
            std::string result(size, 0);
            sysctlbyname("hw.machine", result.data(), &size, nullptr, 0);
            if (!result.empty() && result.back() == '\0')
            {
                result.pop_back();
            }
            return result;
        }
        
        std::string get_device_name()
        {
            return nsstring_to_std([[UIDevice currentDevice] name]);
        }
        
        int get_processor_count()
        {
            return (int)[[NSProcessInfo processInfo] processorCount];
        }
        
        uint64_t get_physical_memory()
        {
            return [[NSProcessInfo processInfo] physicalMemory];
        }
        
        bool is_ipad()
        {
            return [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad;
        }
        
        bool is_simulator()
        {
            size_t size = 0;
            sysctlbyname("hw.machine", nullptr, &size, nullptr, 0);
            if (size == 0)
            {
                return false;
            }
            std::string model(size, 0);
            sysctlbyname("hw.machine", model.data(), &size, nullptr, 0);
            return model.find("iPhone") == std::string::npos && model.find("iPad") == std::string::npos && model.find("iPod") == std::string::npos;
        }
    }
    
    namespace power
    {
        class LowPowerObserver
        {
        public:
            explicit LowPowerObserver(void (*callback)(bool))
                : m_callback(callback)
            {
                NSNotificationCenter* center = [NSNotificationCenter defaultCenter];
                m_observer = [center addObserverForName:NSProcessInfoPowerStateDidChangeNotification
                                        object:nil
                                        queue:[NSOperationQueue mainQueue]
                                        usingBlock:^(NSNotification*) {
                    if (m_callback)
                    {
                        m_callback(is_low_power_mode_enabled());
                    }
                }];
            }
            
            ~LowPowerObserver()
            {
                if (m_observer)
                {
                    [[NSNotificationCenter defaultCenter] removeObserver:m_observer];
                }
            }
            
        private:
            id m_observer = nil;
            void (*m_callback)(bool) = nullptr;
        };
        
        bool is_low_power_mode_enabled()
        {
            return [[NSProcessInfo processInfo] isLowPowerModeEnabled];
        }
        
        float get_battery_level()
        {
            UIDevice* device = [UIDevice currentDevice];
            device.batteryMonitoringEnabled = YES;
            float level = device.batteryLevel;
            return level;
        }
        
        bool is_plugged_in()
        {
            UIDevice* device = [UIDevice currentDevice];
            device.batteryMonitoringEnabled = YES;
            return device.batteryState == UIDeviceBatteryStateCharging || device.batteryState == UIDeviceBatteryStateFull;
        }
        
        BatteryState get_battery_state()
        {
            UIDevice* device = [UIDevice currentDevice];
            device.batteryMonitoringEnabled = YES;
            switch (device.batteryState)
            {
            case UIDeviceBatteryStateUnplugged:
                return BatteryState::Unplugged;
            case UIDeviceBatteryStateCharging:
                return BatteryState::Charging;
            case UIDeviceBatteryStateFull:
                return BatteryState::Full;
            default:
                return BatteryState::Unknown;
            }
        }
        
        void* register_low_power_mode_observer(void (*callback)(bool enabled))
        {
            if (!callback)
            {
                return nullptr;
            }
            LowPowerObserver* observer = new LowPowerObserver(callback);
            callback(is_low_power_mode_enabled());
            return observer;
        }
        
        void unregister_low_power_mode_observer(void* handle)
        {
            if (!handle)
            {
                return;
            }
            LowPowerObserver* observer = static_cast<LowPowerObserver*>(handle);
            delete observer;
        }
    }
    
    namespace background
    {
        uint32_t begin_background_task(const char* name)
        {
            UIBackgroundTaskIdentifier identifier = [[UIApplication sharedApplication] beginBackgroundTaskWithName:name ? [NSString stringWithUTF8String:name] : nil
                                                                    expirationHandler:^{ }];
            if (identifier == UIBackgroundTaskInvalid)
            {
                return 0;
            }
            return static_cast<uint32_t>(identifier);
        }
        
        void end_background_task(uint32_t task_id)
        {
            if (task_id == 0)
            {
                return;
            }
            [[UIApplication sharedApplication] endBackgroundTask:static_cast<UIBackgroundTaskIdentifier>(task_id)];
        }
        
        bool is_background()
        {
            return [UIApplication sharedApplication].applicationState == UIApplicationStateBackground || [UIApplication sharedApplication].applicationState == UIApplicationStateInactive;
        }
        
        bool request_extended_background_time()
        {
            UIBackgroundTaskIdentifier identifier = [[UIApplication sharedApplication] beginBackgroundTaskWithExpirationHandler:^{ }];
            if (identifier == UIBackgroundTaskInvalid)
            {
                return false;
            }
            [[UIApplication sharedApplication] endBackgroundTask:identifier];
            return true;
        }
    }
    
    namespace threading
    {
        void set_thread_qos_class(QoSClass qos)
        {
            NSQualityOfService qosValue = NSQualityOfServiceDefault;
            switch (qos)
            {
            case QoSClass::UserInteractive:
                qosValue = NSQualityOfServiceUserInteractive;
                break;
            case QoSClass::UserInitiated:
                qosValue = NSQualityOfServiceUserInitiated;
                break;
            case QoSClass::Utility:
                qosValue = NSQualityOfServiceUtility;
                break;
            case QoSClass::Background:
                qosValue = NSQualityOfServiceBackground;
                break;
            default:
                break;
            }
            [[NSOperationQueue currentQueue] setQualityOfService:qosValue];
        }
        
        void set_thread_name(const char* name)
        {
            if (!name)
            {
                return;
            }
            [[NSThread currentThread] setName:[NSString stringWithUTF8String:name]];
        }
    }
    
    namespace notifications
    {
        void post_local_notification(const char* title, const char* body)
        {
            if (!title && !body)
            {
                return;
            }
            UNMutableNotificationContent* content = [[UNMutableNotificationContent alloc] init];
            if (title)
            {
                content.title = [NSString stringWithUTF8String:title];
            }
            if (body)
            {
                content.body = [NSString stringWithUTF8String:body];
            }
            UNTimeIntervalNotificationTrigger* trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:1 repeats:NO];
            UNNotificationRequest* request = [UNNotificationRequest requestWithIdentifier:[[NSUUID UUID] UUIDString] content:content trigger:trigger];
            [[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:request withCompletionHandler:nil];
        }
        
        void request_notification_permission()
        {
            [[UNUserNotificationCenter currentNotificationCenter] requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge)
                                                        completionHandler:^(BOOL granted, NSError*) {
                // No-op
            }];
        }
        
        bool has_notification_permission()
        {
            auto semaphore = dispatch_semaphore_create(0);
            __block BOOL granted = NO;
            [[UNUserNotificationCenter currentNotificationCenter] getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings* settings) {
                granted = settings.authorizationStatus == UNAuthorizationStatusAuthorized || settings.authorizationStatus == UNAuthorizationStatusProvisional;
                dispatch_semaphore_signal(semaphore);
            }];
            dispatch_semaphore_wait(semaphore, DISPATCH_TIME_FOREVER);
            return granted == YES;
        }
    }
    
    namespace timers
    {
        uint64_t get_nanoseconds()
        {
            static mach_timebase_info_data_t timebase = {0, 0};
            if (timebase.denom == 0)
            {
                mach_timebase_info(&timebase);
            }
            uint64_t time = mach_absolute_time();
            return time * timebase.numer / timebase.denom;
        }
        
        double get_uptime()
        {
            return [[NSProcessInfo processInfo] systemUptime];
        }
    }
}
