# iOS Platform-Specific Caveats

Known limitations, restrictions, and workarounds when running RPCS3 on iOS/iPadOS.

## Table of Contents
- [JIT Compilation Restrictions](#jit-compilation-restrictions)
- [Memory Limitations](#memory-limitations)
- [Performance Considerations](#performance-considerations)
- [Graphics Limitations](#graphics-limitations)
- [Audio Limitations](#audio-limitations)
- [Input Limitations](#input-limitations)
- [File System Restrictions](#file-system-restrictions)
- [Network Limitations](#network-limitations)
- [App Store Restrictions](#app-store-restrictions)
- [Known Issues](#known-issues)
- [Workarounds](#workarounds)

## JIT Compilation Restrictions

### The Problem

iOS restricts dynamic code execution for security reasons:

- **Memory cannot be both writable and executable simultaneously**
- Apps cannot mark memory pages as `PROT_EXEC` after writing to them
- This prevents JIT (Just-In-Time) compilation used by RPCS3's recompilers

### Impact

**Without JIT:**
- PPU (PowerPC) recompiler: **~10-20x slower** (falls back to interpreter)
- SPU recompiler: **~15-30x slower** (falls back to interpreter)
- Overall game performance: **~5-10x slower** depending on CPU/GPU balance

**With JIT:**
- Near-native x86/ARM64 performance via LLVM/ASMJIT recompilers

### Workarounds

#### 1. Jailbreak (Full JIT Access)

If your device is jailbroken:

```bash
# JIT works natively with jailbreak tweaks like:
# - libhooker
# - Substrate
# - unc0ver/taurine/checkra1n
```

No special configuration needed - RPCS3 will detect and use JIT.

#### 2. AltStore/AltServer (Enable JIT on non-jailbroken devices)

[AltStore](https://altstore.io/) can enable JIT per-session:

```
1. Install RPCS3 via AltStore/Sideloadly
2. With device on same Wi-Fi as AltServer (running on Mac/PC):
   - Open AltStore
   - My Apps > RPCS3 > Enable JIT
3. Launch RPCS3 (JIT active until app is closed)
```

**Limitation**: Must re-enable JIT each time app is launched.

#### 3. Debugger Method (Xcode)

Connect device to Mac with Xcode:

```
1. In Xcode: Debug > Attach to Process by PID or Name...
2. Type: rpcs3
3. Once attached, debugger grants JIT permission
4. Disconnect cable (JIT remains active until app closes)
```

**Limitation**: Requires Mac with Xcode and USB cable.

#### 4. Developer Mode + debugserver (iOS 16+)

On iOS 16+, enable Developer Mode:

```
Settings > Privacy & Security > Developer Mode > ON
(Restart device)

Then use debugserver to attach and enable JIT
```

#### 5. Interpreter Mode (No JIT)

Fallback when JIT unavailable:

```cpp
// RPCS3 automatically detects JIT availability
// Settings > CPU > Decoder:
// - PPU: Interpreter (Fast)
// - SPU: Interpreter (Fast)
```

**Performance**: Playable for 2D/simple games, slow for 3D games.

**Battery**: Actually better than JIT (less CPU intensive).

### Detection in Code

```cpp
#ifdef TARGET_OS_IPHONE
bool check_jit_available() {
    void* test_page = mmap(nullptr, 4096,
                           PROT_READ | PROT_WRITE | PROT_EXEC,
                           MAP_PRIVATE | MAP_ANONYMOUS | MAP_JIT,
                           -1, 0);
    
    if (test_page == MAP_FAILED) {
        return false; // JIT not available
    }
    
    munmap(test_page, 4096);
    return true; // JIT available
}
#endif
```

## Memory Limitations

### iOS Memory Limits

Unlike desktop platforms, iOS enforces strict per-app memory limits:

| Device              | RAM  | App Limit (Approx) |
|---------------------|------|--------------------|
| iPhone 8/X          | 2GB  | ~700MB             |
| iPhone 11           | 4GB  | ~1.4GB             |
| iPhone 12/13        | 4-6GB| ~2GB               |
| iPhone 14/15 Pro    | 6-8GB| ~3GB               |
| iPad (regular)      | 3-4GB| ~1.2GB             |
| iPad Pro (2020+)    | 6-16GB| ~4-8GB            |

### Impact on RPCS3

**PS3 uses 512MB RAM**, but RPCS3 needs additional memory for:
- Shader cache: ~500MB - 2GB (depends on game)
- Texture cache: ~300MB - 1GB
- JIT code cache: ~200MB - 500MB
- Qt UI framework: ~100MB
- System overhead: ~200MB

**Total**: ~2GB - 5GB for comfortable operation

### Memory Pressure Handling

RPCS3 must respond to memory warnings:

```objc
- (void)applicationDidReceiveMemoryWarning:(UIApplication *)application {
    // Clear caches
    shader_cache->clear_unused();
    texture_cache->evict_lru();
    
    // Reduce quality
    if (memory_critical) {
        reduce_resolution_scale();
        disable_high_quality_textures();
    }
}
```

### Recommendations

- **Minimum**: 4GB device (iPhone 11, iPad 8th gen)
- **Recommended**: 6GB+ device (iPhone 12 Pro, iPad Pro)
- Close all background apps before running RPCS3
- Disable "Background App Refresh" for other apps
- Monitor memory in Settings > RPCS3 > Debug > Memory Info

### Memory Limit Exceeded

If app crashes with `0xdead10cc` (killed by jetsam):

```
Crash log shows: Exception Type: EXC_RESOURCE (RESOURCE_TYPE_MEMORY)
```

**Solutions:**
- Use device with more RAM
- Lower resolution scale
- Disable high-resolution textures
- Clear shader cache
- Close and reopen app periodically

## Performance Considerations

### CPU Architecture Differences

PS3 uses **Cell Broadband Engine** (Power Architecture):
- 1x PPE (PowerPC core) @ 3.2 GHz
- 6x SPE (SIMD co-processors) @ 3.2 GHz

iOS devices use **ARM64** (Apple Silicon):
- Performance cores: High frequency, out-of-order
- Efficiency cores: Lower power, in-order

**Challenge**: Translating Cell's unique architecture to ARM64.

### Thermal Throttling

iOS devices are passively cooled:

```
After ~10-15 minutes of intensive gaming:
- CPU frequency reduced by ~30-50%
- GPU frequency reduced by ~20-40%
- Performance drops significantly
```

**Mitigation:**
- Take breaks to let device cool
- Use external cooling (fan, case with ventilation)
- Reduce settings (resolution scale, frame rate)
- Enable frame limiter to reduce heat

### Battery Life

RPCS3 is very power-intensive:

| Usage Mode          | Battery Life (Estimate) |
|---------------------|-------------------------|
| Menu/Config         | ~6-8 hours              |
| 2D Games            | ~3-4 hours              |
| 3D Games (Medium)   | ~2-3 hours              |
| 3D Games (Max)      | ~1-2 hours              |

**Power Saving:**
- Enable Low Power Mode (iOS)
- Set frame limit to 30 FPS
- Reduce resolution scale
- Lower brightness

### Performance vs. Desktop

Expected performance compared to desktop RPCS3:

| Component           | Performance vs. Desktop |
|---------------------|-------------------------|
| PPU (with JIT)      | ~60-80%                 |
| PPU (no JIT)        | ~5-10%                  |
| SPU (with JIT)      | ~50-70%                 |
| SPU (no JIT)        | ~3-7%                   |
| GPU (Metal/Vulkan)  | ~70-90%                 |

High-end iPad Pro (M1/M2) can match mid-range desktop performance with JIT enabled.

## Graphics Limitations

### Vulkan via MoltenVK

iOS doesn't support Vulkan natively. RPCS3 uses **MoltenVK** to translate Vulkan to Metal:

```
RPCS3 (Vulkan API) → MoltenVK (Translation Layer) → Metal (iOS Native)
```

### MoltenVK Limitations

**1. Feature Differences:**
```
Missing Vulkan features:
- VK_KHR_pipeline_statistics_query (partial)
- Some texture formats (BCn compression on older devices)
- Geometry shaders (must be translated to compute)
- Tessellation shaders (limited)
```

**2. Performance Overhead:**
```
- Translation layer adds ~5-10% overhead
- Some Vulkan idioms don't map efficiently to Metal
- Descriptor set updates are more expensive
```

**3. Shader Translation:**
```
GLSL/SPIR-V → spirv-cross → Metal Shading Language (MSL)
- Extra compile time
- Potential optimization differences
```

### Graphics API Quirks

**Y-Axis Flip:**
```
Vulkan: origin top-left
Metal: origin bottom-left (requires viewport adjustment)
```

**Texture Formats:**
```
Some PS3 texture formats not directly supported on iOS:
- Swizzled textures: Must be deswizzled
- DXT1-5: Supported on A9+ (iPhone 6S+)
- Older devices: Software decompression (slower)
```

**Resolution Limits:**
```
Metal texture size limits (device-dependent):
- iPhone/iPad (A11+): 16384x16384
- Older: 8192x8192
```

### Frame Buffer Limitations

iOS restricts framebuffer access:

```cpp
// Can't read from framebuffer while rendering (resource hazard)
// Must insert barrier or use separate texture:
vkCmdPipelineBarrier(...);
```

### Metal-Specific Issues

**Shader Compilation:**
```
- First run: Heavy shader compilation (stuttering)
- Subsequent runs: Uses shader cache (smooth)
- Can take 30-60 seconds to compile shader cache for large games
```

**Memory Budget:**
```
Metal manages GPU memory automatically
- May evict textures/buffers under pressure
- Can cause hitches if resources need to be reloaded
```

## Audio Limitations

### Audio Backends

**Available on iOS:**
- ✅ Cubeb (via CoreAudio)
- ✅ FAudio (via XAudio2 emulation)

**Not available:**
- ❌ XAudio2 (Windows only)
- ❌ ALSA (Linux only)

### Audio Latency

iOS audio latency is higher than desktop:

```
Desktop: ~10-20ms
iOS: ~30-50ms (default)
iOS (low latency mode): ~15-25ms
```

**Configuration:**
```
Settings > Audio
- Buffer Duration: 80-100ms (default)
- Lower values: Less latency, more CPU usage, possible crackling
- Higher values: More latency, less CPU usage, smoother audio
```

### Background Audio

iOS may suspend audio when app is backgrounded:

```objc
// Must request background audio permission
AVAudioSession *session = [AVAudioSession sharedInstance];
[session setCategory:AVAudioSessionCategoryPlayback error:nil];
[session setActive:YES error:nil];
```

Add to Info.plist:
```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

### Bluetooth Audio

Bluetooth introduces additional latency:

```
Bluetooth: +50-150ms latency (codec-dependent)
- Use wired headphones for best audio sync
- Or adjust audio delay in RPCS3 settings
```

## Input Limitations

### Supported Input Methods

| Input Type                | Support Level |
|---------------------------|---------------|
| Touch Screen              | ✅ Virtual gamepad overlay |
| MFi Controllers           | ✅ Native support |
| DualShock 4 (iOS 13+)     | ✅ Bluetooth |
| DualSense (iOS 14.5+)     | ✅ Bluetooth |
| Xbox Controllers (iOS 13+)| ✅ Bluetooth |
| Keyboard/Mouse            | ⚠️ Limited (iPad with accessories) |
| DS3 (DualShock 3)         | ❌ Not supported |

### Touch Controls Limitations

```
- No analog pressure sensitivity (digital only)
- Occludes screen (fingers cover display)
- Less precise than physical controller
- Haptic feedback basic (compared to DualShock rumble)
```

### Keyboard/Mouse

Only works on iPad with:
- Magic Keyboard
- Bluetooth keyboard/mouse
- USB keyboard/mouse (via adapter)

**Limitations:**
```
- Mouse capture doesn't work reliably
- Some keyboard shortcuts conflict with iOS
- Not all keys are mappable
```

### Sensor Input

PS3 Sixaxis motion controls:

```
iOS device has accelerometer/gyroscope
- Can map to PS3 motion controls
- Requires holding device (awkward for gaming)
- Generally not practical
```

## File System Restrictions

### Sandbox Restrictions

iOS apps run in a sandbox with limited file access:

```
Read/Write allowed:
✅ App's Documents directory
✅ App's Library directory
✅ Files app (user-selected files via picker)
✅ iCloud Drive (with entitlement)
✅ External storage (iOS 13+, USB/SD card)

Blocked:
❌ System directories
❌ Other apps' directories
❌ Arbitrary paths
```

### File Picker Required

Cannot directly access file paths:

```objc
// Must use UIDocumentPickerViewController
UIDocumentPickerViewController *picker = 
    [[UIDocumentPickerViewController alloc] 
        initForOpeningContentTypes:@[UTTypePKG]];
[self presentViewController:picker animated:YES completion:nil];
```

### File Size Limits

**Over-the-air (OTA) app limit:**
```
- Apps > 200MB: Require Wi-Fi to download
- Consider splitting large assets into downloadable content
```

**Storage limit:**
```
No hard limit, but apps should:
- Clean up temporary files
- Respect available device storage
- Warn user if running low on space
```

### Symbolic Links

**Not supported** in iOS app sandbox:
```cpp
// This will fail:
symlink("/path/to/target", "/path/to/link");
```

**Workaround**: Use file references or copy files.

## Network Limitations

### RPCN (RPCS3 Network)

Works on iOS with caveats:

```
✅ Can connect to RPCN servers
✅ Online multiplayer works
⚠️  Requires network permission prompt
⚠️  iOS may throttle background network on cellular
```

### UPnP Port Forwarding

Not reliably supported:

```
iOS restricts raw socket access
- Automatic port forwarding may not work
- Manual router configuration recommended
```

### VPN/Proxy

May interfere with RPCN:

```
- Some VPNs block UDP (needed for RPCN voice)
- High latency VPNs cause lag
- Use split tunneling if available
```

### Cellular Data

Using cellular for online gaming:

```
- Works but consumes data (~50-100 MB/hour)
- Higher latency than Wi-Fi
- May be throttled by carrier
- Recommend Wi-Fi for best experience
```

## App Store Restrictions

### Cannot Distribute on App Store

RPCS3 violates several App Store guidelines:

**Reason 1: JIT Compilation**
```
App Store Review Guideline 2.5.2:
"Apps should be self-contained in their bundles, and may not read or 
write data outside the designated container area..."

JIT requires runtime code generation → Violation
```

**Reason 2: Emulator**
```
Guideline 4.7:
"Mini apps, mini-games, streaming games, chatbots, plug-ins, and game 
emulators are not permitted."
```

**Reason 3: Firmware Requirement**
```
Requires user to supply PS3 firmware (copyrighted)
- Can't bundle firmware
- Can't link to unofficial sources
```

### Distribution Methods

**Sideloading:**
```
1. Xcode (free dev account, 7-day certificate)
2. AltStore (free, requires Mac/PC nearby)
3. Sideloadly (free, requires Mac/PC)
4. Paid dev account ($99/year, 1-year certificate)
5. Enterprise certificate (requires organization)
```

**TestFlight:**
```
- Limited to 90 days
- Max 10,000 external testers
- Still requires developer account
```

## Known Issues

### Crashes

**Issue**: Random crashes with `EXC_BAD_ACCESS`
```
Cause: JIT code generation on non-jailbroken device without proper enablement
Fix: Ensure JIT is enabled via AltStore or debugger
```

**Issue**: Crash with `0xdead10cc`
```
Cause: Memory limit exceeded
Fix: Close background apps, use device with more RAM
```

### Graphics Glitches

**Issue**: Flickering textures
```
Cause: MoltenVK synchronization issue
Fix: Enable "Strict Rendering Mode" in RPCS3 settings
```

**Issue**: Black screen after loading
```
Cause: Incompatible shader
Fix: Clear shader cache and rebuild
```

### Performance

**Issue**: Stuttering during gameplay
```
Cause: Shader compilation on-the-fly
Fix: Let game run for a while to build shader cache
```

**Issue**: Performance degradation over time
```
Cause: Thermal throttling
Fix: Let device cool down, reduce settings
```

### Audio

**Issue**: Audio crackling/popping
```
Cause: Audio buffer underruns
Fix: Increase audio buffer duration (Settings > Audio > 100-120ms)
```

**Issue**: Audio out of sync with video
```
Cause: Bluetooth latency
Fix: Use wired headphones or adjust audio delay
```

## Workarounds

### Maximize Performance

1. **Enable JIT** (AltStore/debugger method)
2. **Close all background apps**
3. **Disable Background App Refresh** (Settings > General)
4. **Use Airplane Mode** (disable network if not needed)
5. **Lower brightness** (reduces heat, saves battery)
6. **External cooling** (small USB fan)
7. **Reduce RPCS3 settings** (resolution, effects)

### Extend Battery Life

```
1. Enable iOS Low Power Mode
2. Set frame limit to 30 FPS
3. Lower resolution scale to 100%
4. Disable debug overlay
5. Reduce audio buffer size (less processing)
6. Use dark mode (OLED screens)
```

### Reduce Memory Usage

```
1. Clear shader cache periodically
2. Disable high-resolution textures
3. Lower texture cache size
4. Restart app every few hours
5. Don't use multiple apps simultaneously
```

### Improve Compatibility

```
1. Use latest RPCS3 build (bug fixes)
2. Update iOS to latest version (OS improvements)
3. Check compatibility database for game-specific settings
4. Try different rendering modes (Vulkan settings)
5. Report issues with detailed logs
```

## Platform Comparison

| Feature                | Desktop | iOS (Jailbroken) | iOS (Non-JB) |
|------------------------|---------|------------------|--------------|
| PPU Recompiler (LLVM)  | ✅ Full | ✅ Full          | ❌ No JIT    |
| SPU Recompiler (LLVM)  | ✅ Full | ✅ Full          | ❌ No JIT    |
| Vulkan Rendering       | ✅ Native| ⚠️ MoltenVK     | ⚠️ MoltenVK  |
| Memory Limit           | ✅ 16GB+| ⚠️ 2-8GB        | ⚠️ 2-8GB     |
| Thermal Management     | ✅ Active| ❌ Passive      | ❌ Passive   |
| File System Access     | ✅ Full | ✅ Full         | ⚠️ Sandbox   |
| Debugging Tools        | ✅ Full | ✅ Most         | ⚠️ Limited   |
| Update Frequency       | ✅ Auto | ⚠️ Manual       | ⚠️ Manual    |

## Future Improvements

**Planned:**
- Ahead-of-Time (AOT) compilation for iOS (no runtime JIT needed)
- Improved interpreter performance (NEON optimizations)
- Better thermal throttling detection and response
- Metal native backend (bypass MoltenVK overhead)
- Async shader compilation optimizations

**Investigating:**
- Static recompilation for specific games
- CloudKit for save sync across devices
- StoreKit integration for optional donations
- Widget support (game library, quick launch)

## Getting Help

If you encounter iOS-specific issues:

1. Check this document for known issues/workarounds
2. Review RPCS3 compatibility database
3. Search RPCS3 Discord/Forums for iOS discussions
4. Create detailed bug report with:
   - iOS version
   - Device model
   - RPCS3 version
   - JIT enabled? (Yes/No)
   - Logs (Console.app output)
   - Crash report (if applicable)

## Resources

- [iOS App Programming Guide](https://developer.apple.com/library/archive/documentation/iPhone/Conceptual/iPhoneOSProgrammingGuide/)
- [MoltenVK Limitations](https://github.com/KhronosGroup/MoltenVK/blob/master/Docs/MoltenVK_Runtime_UserGuide.md#known-moltenvk-limitations)
- [AltStore](https://altstore.io/)
- [iOS JIT Research](https://worthdoingbadly.com/jit/)
