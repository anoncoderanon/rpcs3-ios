#pragma once

#ifdef __APPLE__

#ifdef __OBJC__
#import <Metal/Metal.h>
#else
typedef void* id;
#endif

namespace mtl
{
	class device;
	class command_buffer;

	class command_queue
	{
	private:
		const device& m_device;
		id m_queue;
		id m_current_command_buffer;

	public:
		explicit command_queue(const device& dev);
		~command_queue();

		bool initialize();
		void shutdown();

		void begin();
		void end();
		void submit();

		id get_queue() const { return m_queue; }
		id get_current_command_buffer() const { return m_current_command_buffer; }

		bool is_valid() const { return m_queue != nullptr; }
	};
}

#endif
