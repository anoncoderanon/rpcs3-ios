#pragma once

#ifdef __APPLE__

#ifdef __OBJC__
#import <Metal/Metal.h>
#else
typedef void* id;
#endif

#include <string>

namespace mtl
{
	class device
	{
	private:
		id m_device;
		std::string m_device_name;

	public:
		device();
		~device();

		bool initialize();
		void shutdown();

		id get_device() const { return m_device; }
		const std::string& get_device_name() const { return m_device_name; }

		bool is_valid() const { return m_device != nullptr; }
	};
}

#endif
