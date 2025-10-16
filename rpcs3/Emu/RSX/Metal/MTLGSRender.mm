#ifdef __APPLE__

#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>

#include "MTLGSRender.h"
#include "util/logs.hpp"

LOG_CHANNEL(mtl_log, "MTL");

namespace mtl
{
    MTLGSRender::MTLGSRender(utils::serial* ar) noexcept
        : GSRender(ar)
    {
    }

    MTLGSRender::~MTLGSRender()
    {
        shutdown();
    }

    bool MTLGSRender::initialize_device()
    {
        m_device = std::make_unique<mtl::device>();
        if (!m_device->initialize())
        {
            mtl_log.error("Failed to initialize Metal device");
            return false;
        }

        m_command_queue = std::make_unique<mtl::command_queue>(*m_device);
        if (!m_command_queue->initialize())
        {
            mtl_log.error("Failed to initialize command queue");
            return false;
        }

        m_resource_manager = std::make_unique<mtl::resource_manager>(*m_device);
        m_swapchain = std::make_unique<mtl::swapchain>(*m_device, *m_command_queue);

        return true;
    }

    void MTLGSRender::initialize_swapchain()
    {
        mtl::window_handle window{};
        window.view = m_context;
        window.width = 1280;
        window.height = 720;

        if (!m_swapchain->initialize(window))
        {
            mtl_log.error("Failed to initialize Metal swapchain");
        }
    }

    void MTLGSRender::shutdown()
    {
        if (m_swapchain)
        {
            m_swapchain->shutdown();
            m_swapchain.reset();
        }
        m_resource_manager.reset();
        m_command_queue.reset();
        m_device.reset();
        m_initialized = false;
    }

    void MTLGSRender::on_init_thread()
    {
        if (m_initialized)
        {
            return;
        }

        if (!initialize_device())
        {
            fmt::throw_exception("Failed to initialize Metal backend");
        }

        initialize_swapchain();
        m_initialized = true;
    }

    void MTLGSRender::on_exit()
    {
        shutdown();
    }

    void MTLGSRender::flip(const rsx::display_flip_info_t& info)
    {
        if (!m_swapchain)
        {
            return;
        }

        m_swapchain->present(info);
    }

    void MTLGSRender::clear_surface(u32 mask)
    {
        // TODO: Implement Metal clear using command encoder
    }

    void MTLGSRender::begin()
    {
        if (!m_initialized)
        {
            return;
        }

        m_command_queue->begin();
    }

    void MTLGSRender::end()
    {
        if (!m_initialized)
        {
            return;
        }

        m_command_queue->end();
    }

    void MTLGSRender::emit_geometry(u32)
    {
        // TODO: Implement draw calls
    }
}

#endif
