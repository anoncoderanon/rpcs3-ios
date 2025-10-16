#pragma once

#ifdef __APPLE__

#ifdef __OBJC__
#import <Metal/Metal.h>
#else
typedef void* id;
#endif

#include <cstdint>

namespace mtl
{
	class device;

	class resource_manager
	{
	private:
		const device& m_device;

	public:
		explicit resource_manager(const device& dev);
		~resource_manager();

		id create_buffer(size_t size, uint32_t options = 0);
		id create_texture(uint32_t width, uint32_t height, uint32_t format);

		void release_buffer(id buffer);
		void release_texture(id texture);
	};
}

#endif
