#pragma once

#ifdef __APPLE__

#ifdef __OBJC__
#import <Metal/Metal.h>
#else
typedef unsigned long MTLPixelFormat;
#endif

#include "Emu/RSX/gcm_enums.h"
#include <cstdint>

namespace mtl
{
	struct format_traits
	{
		MTLPixelFormat format;
		bool is_supported;
		bool is_depth;
		bool is_stencil;
	};

	class format_helper
	{
	public:
		static MTLPixelFormat get_compatible_color_format(rsx::surface_color_format gcm_format);
		static MTLPixelFormat get_compatible_depth_format(rsx::surface_depth_format2 gcm_format);
		static format_traits get_format_traits(MTLPixelFormat format);
		static bool is_depth_stencil_format(MTLPixelFormat format);
	};
}

#endif
