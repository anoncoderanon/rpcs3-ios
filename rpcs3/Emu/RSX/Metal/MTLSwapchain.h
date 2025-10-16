#pragma once

#ifdef __APPLE__

#ifdef __OBJC__
#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>
#else
typedef void* id;
#endif

#include "Emu/RSX/display.h"
#include <cstdint>

namespace mtl
{
	class device;
	class command_queue;

	struct window_handle
	{
		void* view = nullptr;
		uint32_t width = 0;
		uint32_t height = 0;
	};

	class swapchain
	{
	private:
		const device& m_device;
		const command_queue& m_command_queue;
		id m_metal_layer;
		id m_current_drawable;
		window_handle m_window;

	public:
		swapchain(const device& dev, const command_queue& queue);
		~swapchain();

		bool initialize(const window_handle& window);
		void shutdown();
		void present(const rsx::display_flip_info_t& info);

		id get_current_drawable();
		bool acquire_next_drawable();

		uint32_t get_width() const { return m_window.width; }
		uint32_t get_height() const { return m_window.height; }
	};
}

#endif
