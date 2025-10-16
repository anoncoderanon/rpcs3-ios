#pragma once

#include <string>

#ifdef __APPLE__
#include <TargetConditionals.h>
#if TARGET_OS_IPHONE

namespace ios_filesystem
{
	// Initialize iOS-specific paths - must be called early in app lifecycle
	void initialize_paths();
	
	// Get the documents directory for user-visible files (iTunes File Sharing)
	std::string get_documents_dir();
	
	// Import a file using UIDocumentPicker
	// Returns the path to the imported file, or empty string on failure/cancel
	std::string import_file_with_picker(const std::string& allowed_types = "public.data");
	
	// Export a file using UIDocumentPicker
	// Returns true on success
	bool export_file_with_picker(const std::string& source_path, const std::string& suggested_name = "");
	
	// Request access to a directory (for persistent access)
	// Returns the path if access granted, empty string otherwise
	std::string request_directory_access();
	
	// Check if we have persistent access to a directory
	bool has_directory_access(const std::string& path);
	
	// Start accessing a security-scoped resource
	bool start_accessing_security_scoped_resource(const std::string& path);
	
	// Stop accessing a security-scoped resource
	void stop_accessing_security_scoped_resource(const std::string& path);
}

#endif
#endif
