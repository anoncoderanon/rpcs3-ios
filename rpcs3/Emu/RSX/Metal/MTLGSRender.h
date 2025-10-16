#pragma once

#ifdef __APPLE__

#include "Emu/RSX/GSRender.h"
#include "MTLDevice.h"
#include "MTLCommandQueue.h"
#include "MTLResourceManager.h"
#include "MTLSwapchain.h"
#include "MTLFormats.h"

#include <memory>

namespace mtl
{
	class MTLGSRender : public GSRender
	{
	private:
		std::unique_ptr<mtl::device> m_device;
		std::unique_ptr<mtl::command_queue> m_command_queue;
		std::unique_ptr<mtl::resource_manager> m_resource_manager;
		std::unique_ptr<mtl::swapchain> m_swapchain;

		bool m_initialized = false;

	public:
		MTLGSRender() noexcept : MTLGSRender(nullptr) {}
		MTLGSRender(utils::serial* ar) noexcept;
		~MTLGSRender() override;

		video_renderer renderer_type() const override { return video_renderer::metal; }

	protected:
		void on_init_thread() override;
		void on_exit() override;
		void flip(const rsx::display_flip_info_t& info) override;

		void clear_surface(u32 mask) override;
		void begin() override;
		void end() override;
		void emit_geometry(u32 sub_index) override;

	private:
		bool initialize_device();
		void initialize_swapchain();
		void shutdown();
	};
}

#endif
