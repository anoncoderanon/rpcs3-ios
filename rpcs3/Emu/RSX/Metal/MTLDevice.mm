#ifdef __APPLE__

#import <Metal/Metal.h>

#include "MTLDevice.h"
#include "util/logs.hpp"

LOG_CHANNEL(mtl_device_log, "MTL");

namespace mtl
{
	device::device()
		: m_device(nil)
	{
	}

	device::~device()
	{
		shutdown();
	}

	bool device::initialize()
	{
		id<MTLDevice> default_device = MTLCreateSystemDefaultDevice();

		if (!default_device)
		{
			mtl_device_log.error("No Metal device available");
			return false;
		}

		m_device = default_device;
		m_device_name = [[default_device name] UTF8String];
		mtl_device_log.notice("Using Metal device: %s", m_device_name);

		return true;
	}

	void device::shutdown()
	{
		m_device = nil;
	}
}

#endif
