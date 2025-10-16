#import <Foundation/Foundation.h>

#include "IOSVFSDevice.h"
#include "Utilities/IOSFilesystem.h"
#include "Emu/VFS.h"
#include "Emu/vfs_config.h"

#include <unordered_set>

#ifdef __APPLE__
#include <TargetConditionals.h>
#if TARGET_OS_IPHONE

namespace ios_vfs
{
	namespace
	{
		static std::unordered_set<std::string> s_accessible_roots;

		bool path_is_within_roots(const std::string& path)
		{
			for (const auto& root : s_accessible_roots)
			{
				if (path.starts_with(root))
				{
					return true;
				}
			}
			return false;
		}
	}

	ios_sandbox_device::ios_sandbox_device()
	{
	}

	ios_sandbox_device::~ios_sandbox_device() = default;

	bool ios_sandbox_device::is_path_accessible(const std::string& path) const
	{
		return path_is_within_roots(path);
	}

	bool ios_sandbox_device::ensure_path_access(const std::string& path) const
	{
		if (is_path_accessible(path))
		{
			return true;
		}

		if (ios_filesystem::has_directory_access(path))
		{
			s_accessible_roots.insert(ios_filesystem::get_documents_dir());
			return true;
		}

		return false;
	}

	bool ios_sandbox_device::stat(const std::string& path, fs::stat_t& info)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return false;
		}
		return fs::get_stat(path, info);
	}

	bool ios_sandbox_device::statfs(const std::string& path, fs::device_stat& info)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return false;
		}
		return fs::statfs(path, info);
	}

	bool ios_sandbox_device::remove_dir(const std::string& path)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return false;
		}
		return fs::remove_dir(path);
	}

	bool ios_sandbox_device::create_dir(const std::string& path)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return false;
		}
		return fs::create_dir(path);
	}

	bool ios_sandbox_device::rename(const std::string& from, const std::string& to)
	{
		if (!ensure_path_access(from) || !ensure_path_access(to))
		{
			fs::g_tls_error = fs::error::acces;
			return false;
		}
		return fs::rename(from, to, true);
	}

	bool ios_sandbox_device::remove(const std::string& path)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return false;
		}
		return fs::remove_file(path);
	}

	bool ios_sandbox_device::trunc(const std::string& path, u64 length)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return false;
		}
		return fs::truncate_file(path, length);
	}

	bool ios_sandbox_device::utime(const std::string& path, s64 atime, s64 mtime)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return false;
		}
		return fs::utime(path, atime, mtime);
	}

	std::unique_ptr<fs::file_base> ios_sandbox_device::open(const std::string& path, bs_t<fs::open_mode> mode)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return nullptr;
		}
		return fs::set_virtual_device("/", nullptr)->open(path, mode);
	}

	std::unique_ptr<fs::dir_base> ios_sandbox_device::open_dir(const std::string& path)
	{
		if (!ensure_path_access(path))
		{
			fs::g_tls_error = fs::error::acces;
			return nullptr;
		}
		return fs::set_virtual_device("/", nullptr)->open_dir(path);
	}

	void initialize_ios_vfs()
	{
		s_accessible_roots.insert(fs::get_config_dir());
		s_accessible_roots.insert(fs::get_cache_dir());
		s_accessible_roots.insert(ios_filesystem::get_documents_dir());
		fs::set_virtual_device("ios_sandbox", utils::make_intrusive<ios_sandbox_device>());
	}
}

#endif
#endif
