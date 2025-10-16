#pragma once

#include "Utilities/File.h"

#ifdef __APPLE__
#include <TargetConditionals.h>
#if TARGET_OS_IPHONE

namespace ios_vfs
{
	// Create an iOS-aware virtual device that handles sandbox permissions
	// This wraps normal filesystem operations but ensures sandbox compliance
	class ios_sandbox_device : public fs::device_base
	{
	public:
		ios_sandbox_device();
		~ios_sandbox_device() override;

		bool stat(const std::string& path, fs::stat_t& info) override;
		bool statfs(const std::string& path, fs::device_stat& info) override;
		bool remove_dir(const std::string& path) override;
		bool create_dir(const std::string& path) override;
		bool rename(const std::string& from, const std::string& to) override;
		bool remove(const std::string& path) override;
		bool trunc(const std::string& path, u64 length) override;
		bool utime(const std::string& path, s64 atime, s64 mtime) override;

		std::unique_ptr<fs::file_base> open(const std::string& path, bs_t<fs::open_mode> mode) override;
		std::unique_ptr<fs::dir_base> open_dir(const std::string& path) override;

	private:
		// Check if path is within our sandbox
		bool is_path_accessible(const std::string& path) const;
		
		// Request access if needed for external paths
		bool ensure_path_access(const std::string& path) const;
	};

	// Initialize iOS VFS integration
	void initialize_ios_vfs();
}

#endif
#endif
