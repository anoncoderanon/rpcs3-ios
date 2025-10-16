#ifdef __APPLE__

#import <Metal/Metal.h>

#include "MTLFormats.h"

namespace mtl
{
	MTLPixelFormat format_helper::get_compatible_color_format(rsx::surface_color_format gcm_format)
	{
		switch (gcm_format)
		{
		case rsx::surface_color_format::a8r8g8b8:
		case rsx::surface_color_format::x8r8g8b8:
		case rsx::surface_color_format::a8b8g8r8:
		case rsx::surface_color_format::x8b8g8r8:
		case rsx::surface_color_format::r5g6b5:
		case rsx::surface_color_format::x1r5g5b5:
		case rsx::surface_color_format::a1r5g5b5:
		case rsx::surface_color_format::a4r4g4b4:
		case rsx::surface_color_format::depth24_d8:
		case rsx::surface_color_format::depth24_d8_float:
		case rsx::surface_color_format::depth24:
		case rsx::surface_color_format::depth16:
		default:
			return MTLPixelFormatBGRA8Unorm;
		}
	}

	MTLPixelFormat format_helper::get_compatible_depth_format(rsx::surface_depth_format2 gcm_format)
	{
		switch (gcm_format)
		{
		case rsx::surface_depth_format2::z16:
			return MTLPixelFormatDepth16Unorm;
		case rsx::surface_depth_format2::z24s8:
			return MTLPixelFormatDepth24Unorm_Stencil8;
		case rsx::surface_depth_format2::z24x8:
			return MTLPixelFormatDepth24Unorm_Stencil8;
		case rsx::surface_depth_format2::z24:
			return MTLPixelFormatDepth24Unorm_Stencil8;
		default:
			return MTLPixelFormatDepth32Float;
		}
	}

	format_traits format_helper::get_format_traits(MTLPixelFormat format)
	{
		format_traits traits{};
		traits.format = format;
		traits.is_supported = true;
		traits.is_depth = is_depth_stencil_format(format);
		traits.is_stencil = (format == MTLPixelFormatStencil8);
		return traits;
	}

	bool format_helper::is_depth_stencil_format(MTLPixelFormat format)
	{
		switch (format)
		{
		case MTLPixelFormatDepth16Unorm:
		case MTLPixelFormatDepth24Unorm_Stencil8:
		case MTLPixelFormatDepth32Float:
		case MTLPixelFormatDepth32Float_Stencil8:
		case MTLPixelFormatStencil8:
			return true;
		default:
			return false;
		}
	}
}

#endif
