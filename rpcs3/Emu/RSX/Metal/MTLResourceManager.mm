#ifdef __APPLE__

#import <Metal/Metal.h>

#include "MTLResourceManager.h"
#include "MTLDevice.h"

namespace mtl
{
	resource_manager::resource_manager(const device& dev)
		: m_device(dev)
	{
	}

	resource_manager::~resource_manager() = default;

	id resource_manager::create_buffer(size_t size, uint32_t options)
	{
		id<MTLDevice> metal_device = static_cast<id<MTLDevice>>(m_device.get_device());
		if (!metal_device)
		{
			return nil;
		}

		return [metal_device newBufferWithLength:size options:options];
	}

	id resource_manager::create_texture(uint32_t width, uint32_t height, uint32_t format)
	{
		id<MTLDevice> metal_device = static_cast<id<MTLDevice>>(m_device.get_device());
		if (!metal_device)
		{
			return nil;
		}

		MTLTextureDescriptor* descriptor = [[MTLTextureDescriptor alloc] init];
		descriptor.width = width;
		descriptor.height = height;
		descriptor.pixelFormat = static_cast<MTLPixelFormat>(format);
		descriptor.textureType = MTLTextureType2D;
		descriptor.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;

		id<MTLTexture> texture = [metal_device newTextureWithDescriptor:descriptor];
		[descriptor release];

		return texture;
	}

	void resource_manager::release_buffer(id buffer)
	{
		id<MTLBuffer> metal_buffer = static_cast<id<MTLBuffer>>(buffer);
		[metal_buffer release];
	}

	void resource_manager::release_texture(id texture)
	{
		id<MTLTexture> metal_texture = static_cast<id<MTLTexture>>(texture);
		[metal_texture release];
	}
}

#endif
