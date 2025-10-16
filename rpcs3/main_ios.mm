#ifdef RPCS3_PLATFORM_IOS

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#include "Emu/System.h"
#include "util/logs.hpp"
#include "util/sysinfo.hpp"

#include <clocale>
#include <thread>

LOG_CHANNEL(sys_log, "SYS");

// Minimal headless iOS entry point for RPCS3 core library testing.
// This demonstrates iOS cross-compilation viability without a full UI.

@interface RPCS3AppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation RPCS3AppDelegate

- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    
    sys_log.notice("RPCS3 iOS headless application starting");
    
    // Initialize locale for POSIX compatibility
    std::setlocale(LC_ALL, "C");
    std::setlocale(LC_NUMERIC, "C");
    
    // Log system information
    sys_log.notice("iOS Device: %s", utils::get_system_info().c_str());
    sys_log.notice("CPU cores: %d", std::thread::hardware_concurrency());
    
    // Create a minimal window for iOS requirement
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    self.window.backgroundColor = [UIColor blackColor];
    
    UIViewController *rootViewController = [[UIViewController alloc] init];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 300, 100)];
    label.text = @"RPCS3 Core Initialized";
    label.textColor = [UIColor whiteColor];
    label.textAlignment = NSTextAlignmentCenter;
    label.center = self.window.center;
    [rootViewController.view addSubview:label];
    
    self.window.rootViewController = rootViewController;
    [self.window makeKeyAndVisible];
    
    sys_log.notice("RPCS3 iOS initialization complete");
    
    // TODO: Initialize emulator subsystems once iOS-compatible
    // This would require:
    // - iOS-specific VFS paths (app sandbox)
    // - Metal renderer or headless null renderer
    // - CoreAudio backend via Cubeb
    // - Touch/GameController input handling
    // - Interpreter-only Cell emulation (no JIT)
    
    return YES;
}

- (void)applicationWillResignActive:(UIApplication *)application {
    sys_log.notice("RPCS3 iOS entering background");
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    // Suspend emulation if running
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    // Resume emulation if paused
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    sys_log.notice("RPCS3 iOS became active");
}

- (void)applicationWillTerminate:(UIApplication *)application {
    sys_log.notice("RPCS3 iOS terminating");
    // Cleanup emulator resources
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil,
            NSStringFromClass([RPCS3AppDelegate class]));
    }
}

#endif // RPCS3_PLATFORM_IOS
