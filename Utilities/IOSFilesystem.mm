#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#include "IOSFilesystem.h"
#include "File.h"

#include <string>
#include <unordered_map>
#include <mutex>

#ifdef __APPLE__
#include <TargetConditionals.h>
#if TARGET_OS_IPHONE

// Helper class for document picker delegation
@interface IOSDocumentPickerDelegate : NSObject <UIDocumentPickerDelegate>
@property (copy) void (^completionHandler)(NSURL* _Nullable);
@end

@implementation IOSDocumentPickerDelegate
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls
{
    if (self.completionHandler && urls.count > 0)
    {
        self.completionHandler(urls.firstObject);
    }
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller
{
    if (self.completionHandler)
    {
        self.completionHandler(nil);
    }
}
@end

namespace ios_filesystem
{
    namespace
    {
        static std::string s_documents_dir;
        static std::unordered_map<std::string, id<NSObject>> s_security_scoped_tokens;
        static std::mutex s_tokens_mutex;
    }

    void initialize_paths()
    {
        @autoreleasepool
        {
            NSString* homeDir = NSHomeDirectory();
            NSString* appSupportDir = [homeDir stringByAppendingPathComponent:@"Library/Application Support/rpcs3"]; // Config and persistent data
            NSString* cacheDir = [homeDir stringByAppendingPathComponent:@"Library/Caches/rpcs3"]; // Cache and shaders
            NSString* documentsDir = [homeDir stringByAppendingPathComponent:@"Documents/rpcs3"]; // User-visible files (games, firmware)
            NSString* tempDir = [homeDir stringByAppendingPathComponent:@"tmp/rpcs3"]; // Temporary files

            NSArray<NSString*>* directories = @[ appSupportDir, cacheDir, documentsDir, tempDir ];

            NSFileManager* fileManager = [NSFileManager defaultManager];
            for (NSString* path in directories)
            {
                if (![fileManager fileExistsAtPath:path])
                {
                    nserror* error = nil;
                    [fileManager createDirectoryAtPath:path withIntermediateDirectories:YES attributes:nil error:&error];
                    if (error)
                    {
                        NSLog(@"Failed to create directory %@: %@", path, error);
                    }
                }
            }

            fs::g_ios_app_support_dir = appSupportDir.UTF8String;
            fs::g_ios_cache_dir = cacheDir.UTF8String;
            fs::g_ios_documents_dir = documentsDir.UTF8String;
            fs::g_ios_temp_dir = tempDir.UTF8String;

            if (!fs::g_ios_app_support_dir.ends_with('/')) fs::g_ios_app_support_dir.push_back('/');
            if (!fs::g_ios_cache_dir.ends_with('/')) fs::g_ios_cache_dir.push_back('/');
            if (!fs::g_ios_documents_dir.ends_with('/')) fs::g_ios_documents_dir.push_back('/');
            if (!fs::g_ios_temp_dir.ends_with('/')) fs::g_ios_temp_dir.push_back('/');

            s_documents_dir = fs::g_ios_documents_dir;
        }
    }

    static UIViewController* get_root_view_controller()
    {
        UIWindow* keyWindow = UIApplication.sharedApplication.keyWindow;
        if (!keyWindow)
        {
            keyWindow = UIApplication.sharedApplication.windows.firstObject;
        }
        return keyWindow.rootViewController;
    }

    static UIViewController* get_presenting_view_controller()
    {
        UIViewController* vc = get_root_view_controller();
        while (vc.presentedViewController)
        {
            vc = vc.presentedViewController;
        }
        return vc;
    }

    std::string get_documents_dir()
    {
        if (s_documents_dir.empty())
        {
            initialize_paths();
        }
        return s_documents_dir;
    }

    std::string import_file_with_picker(const std::string& allowed_types)
    {
        __block std::string imported_path;

        dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);

        dispatch_async(dispatch_get_main_queue(), ^{
            @autoreleasepool
            {
                UIDocumentPickerViewController* picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[[UTType typeWithIdentifier:[NSString stringWithUTF8String:allowed_types.c_str()]]]];
                picker.allowsMultipleSelection = NO;

                IOSDocumentPickerDelegate* delegate = [[IOSDocumentPickerDelegate alloc] init];
                delegate.completionHandler = ^(NSURL* _Nullable url)
                {
                    if (url)
                    {
                        [url startAccessingSecurityScopedResource];
                        std::string destination = s_documents_dir + url.lastPathComponent.UTF8String;
                        NSError* error = nil;
                        if ([[NSFileManager defaultManager] copyItemAtPath:url.path toPath:[NSString stringWithUTF8String:destination.c_str()] error:&error])
                        {
                            imported_path = destination;
                        }
                        else if (error)
                        {
                            NSLog(@"Failed to copy imported file: %@", error);
                        }
                        [url stopAccessingSecurityScopedResource];
                    }
                    dispatch_semaphore_signal(semaphore);
                };

                picker.delegate = delegate;

                UIViewController* presenter = get_presenting_view_controller();
                if (presenter)
                {
                    [presenter presentViewController:picker animated:YES completion:nil];
                }
                else
                {
                    NSLog(@"No view controller available to present document picker");
                    dispatch_semaphore_signal(semaphore);
                }
            }
        });

        dispatch_semaphore_wait(semaphore, DISPATCH_TIME_FOREVER);

        return imported_path;
    }

    bool export_file_with_picker(const std::string& source_path, const std::string& suggested_name)
    {
        __block bool success = false;
        dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);

        dispatch_async(dispatch_get_main_queue(), ^{
            @autoreleasepool
            {
                NSURL* url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:source_path.c_str()]];
                UIDocumentPickerViewController* picker = [[UIDocumentPickerViewController alloc] initForExportingURLs:@[ url ] asCopy:YES];
                if (!suggested_name.empty())
                {
                    picker.shouldShowFileExtensions = YES;
                    picker.directoryURL = [NSURL fileURLWithPath:[NSString stringWithUTF8String:s_documents_dir.c_str()]];
                }

                IOSDocumentPickerDelegate* delegate = [[IOSDocumentPickerDelegate alloc] init];
                delegate.completionHandler = ^(NSURL* _Nullable url)
                {
                    success = (url != nil);
                    dispatch_semaphore_signal(semaphore);
                };

                picker.delegate = delegate;

                UIViewController* presenter = get_presenting_view_controller();
                if (presenter)
                {
                    [presenter presentViewController:picker animated:YES completion:nil];
                }
                else
                {
                    NSLog(@"No view controller available to present document picker");
                    dispatch_semaphore_signal(semaphore);
                }
            }
        });

        dispatch_semaphore_wait(semaphore, DISPATCH_TIME_FOREVER);

        return success;
    }

    std::string request_directory_access()
    {
        // iOS doesn't support persistent directory access outside sandbox without user selection
        return s_documents_dir;
    }

    bool has_directory_access(const std::string& path)
    {
        return path.starts_with(s_documents_dir);
    }

    bool start_accessing_security_scoped_resource(const std::string& path)
    {
        NSURL* url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:path.c_str()]];
        if (!url.startAccessingSecurityScopedResource)
        {
            return false;
        }

        BOOL started = [url startAccessingSecurityScopedResource];
        if (started)
        {
            std::lock_guard<std::mutex> lock(s_tokens_mutex);
            s_security_scoped_tokens[path] = url;
        }
        return started;
    }

    void stop_accessing_security_scoped_resource(const std::string& path)
    {
        std::lock_guard<std::mutex> lock(s_tokens_mutex);
        auto it = s_security_scoped_tokens.find(path);
        if (it != s_security_scoped_tokens.end())
        {
            [(NSURL*)it->second stopAccessingSecurityScopedResource];
            s_security_scoped_tokens.erase(it);
        }
    }
}

#endif
#endif
