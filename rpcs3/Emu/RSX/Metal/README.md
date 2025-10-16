# RPCS3 Metal Backend

This directory contains the Metal rendering backend implementation for RPCS3.

## Phase 1: Core Backend (Current)

### Implemented Components

- **MTLDevice**: Device abstraction wrapping MTLDevice
- **MTLCommandQueue**: Command queue management with command buffer creation
- **MTLResourceManager**: Resource creation and management (buffers, textures)
- **MTLSwapchain**: Presentation layer using CAMetalLayer
- **MTLFormats**: RSX to Metal pixel format conversion helpers
- **MTLGSRender**: Main renderer class inheriting from GSRender

### Architecture

The Metal backend follows a similar structure to the Vulkan backend:

```
Metal/
├── MTLGSRender.h/.mm       # Main renderer implementation
├── MTLDevice.h/.mm          # Device wrapper
├── MTLCommandQueue.h/.mm    # Command submission
├── MTLResourceManager.h/.mm # Resource management
├── MTLSwapchain.h/.mm       # Presentation
└── MTLFormats.h/.mm         # Format conversion
```

### Integration Points

- **Enum**: `video_renderer::metal` added to system_config_types.h
- **Factory**: Renderer creation in gui_application.cpp
- **Build**: CMakeLists.txt includes Metal backend on macOS
- **Surface**: gs_frame.cpp sets MetalSurface type for QWindow

### Future Phases

- **Phase 2**: Render passes, descriptors, and pipeline state
- **Phase 3**: Texture cache and vertex/index buffer management
- **Phase 4**: Shader compilation (SPIR-V to Metal IL)
- **Phase 5**: Compute shaders and optimization

### Notes

- Requires macOS 10.13+ (Metal 2)
- Uses Objective-C++ (.mm files) for Metal API calls
- Wrapped in `#ifdef __APPLE__` for portability
