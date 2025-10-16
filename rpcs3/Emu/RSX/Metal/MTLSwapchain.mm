#ifdef __APPLE__

#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>
#import <AppKit/AppKit.h>

#include "MTLSwapchain.h"
#include "MTLDevice.h"
#include "MTLCommandQueue.h"
#include "util/logs.hpp"

LOG_CHANNEL(mtl_swapchain_log, "MTL");

namespace mtl
{
	swapchain::swapchain(const device& dev, const command_queue& queue)
		: m_device(dev)
		, m_command_queue(queue)
		, m_metal_layer(nil)
		, m_current_drawable(nil)
	{
	}

	swapchain::~swapchain()
	{
		shutdown();
	}

	bool swapchain::initialize(const window_handle& window)
	{
		m_window = window;

		if (!m_window.view)
		{
			mtl_swapchain_log.error("Invalid window view provided");
			return false;
		}

		NSView* view = static_cast<NSView*>(m_window.view);
		id<MTLDevice> metal_device = static_cast<id<MTLDevice>>(m_device.get_device());

		if (!metal_device)
		{
			mtl_swapchain_log.error("Invalid Metal device");
			return false;
		}

		CAMetalLayer* layer = [CAMetalLayer layer];
		layer.device = metal_device;
		layer.pixelFormat = MTLPixelFormatBGRA8Unorm;
		layer.framebufferOnly = NO;

		[view setWantsLayer:YES];
		[view setLayer:layer];

		m_metal_layer = layer;

		mtl_swapchain_log.notice("Metal swapchain initialized (%dx%d)", m_window.width, m_window.height);
		return true;
	}

	void swapchain::shutdown()
	{
		m_current_drawable = nil;
		m_metal_layer = nil;
	}

	bool swapchain::acquire_next_drawable()
	{
		if (!m_metal_layer)
		{
			return false;
		}

		CAMetalLayer* layer = static_cast<CAMetalLayer*>(m_metal_layer);
		m_current_drawable = [layer nextDrawable];

		return m_current_drawable != nil;
	}

	id swapchain::get_current_drawable()
	{
		return m_current_drawable;
	}

	void swapchain::present(const rsx::display_flip_info_t&)
	{
		if (!acquire_next_drawable())
		{
			mtl_swapchain_log.error("Failed to acquire drawable");
			return;
		}

		id<MTLCommandBuffer> command_buffer = static_cast<id<MTLCommandBuffer>>(
			m_command_queue.get_current_command_buffer()
		);

		if (!command_buffer)
		{
			mtl_swapchain_log.error("No command buffer available");
			return;
		}

		id<CAMetalDrawable> drawable = static_cast<id<CAMetalDrawable>>(m_current_drawable);
		[command_buffer presentDrawable:drawable];
		[command_buffer commit];

		m_current_drawable = nil;
	}
}

#endif
