#ifdef __APPLE__

#import <Metal/Metal.h>

#include "MTLCommandQueue.h"
#include "MTLDevice.h"

namespace mtl
{
	command_queue::command_queue(const device& dev)
		: m_device(dev)
		, m_queue(nil)
		, m_current_command_buffer(nil)
	{
	}

	command_queue::~command_queue()
	{
		shutdown();
	}

	bool command_queue::initialize()
	{
		id<MTLDevice> metal_device = static_cast<id<MTLDevice>>(m_device.get_device());
		if (!metal_device)
		{
			return false;
		}

		m_queue = [metal_device newCommandQueue];
		return m_queue != nil;
	}

	void command_queue::shutdown()
	{
		m_current_command_buffer = nil;
		m_queue = nil;
	}

	void command_queue::begin()
	{
		if (!m_queue)
		{
			return;
		}

		id<MTLCommandQueue> queue = static_cast<id<MTLCommandQueue>>(m_queue);
		m_current_command_buffer = [queue commandBuffer];
	}

	void command_queue::end()
	{
		if (!m_current_command_buffer)
		{
			return;
		}

		submit();
	}

	void command_queue::submit()
	{
		id<MTLCommandBuffer> command_buffer = static_cast<id<MTLCommandBuffer>>(m_current_command_buffer);
		if (!command_buffer)
		{
			return;
		}

		[command_buffer commit];
		m_current_command_buffer = nil;
	}
}

#endif
