# iOS Debugging Workflows

Comprehensive guide to debugging RPCS3 on iOS using LLDB, Instruments, and other tools.

## Table of Contents
- [Development Build Setup](#development-build-setup)
- [LLDB Debugging](#lldb-debugging)
- [Xcode Instruments](#xcode-instruments)
- [Console Logging](#console-logging)
- [Crash Reports](#crash-reports)
- [Performance Profiling](#performance-profiling)
- [Memory Debugging](#memory-debugging)
- [GPU Debugging](#gpu-debugging)

## Development Build Setup

### Enable Debug Symbols

Configure CMake for debug builds:

```bash
# Debug build with full symbols
cmake -B build-ios-debug \
    -G Xcode \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_TOOLCHAIN_FILE=ios.toolchain.cmake \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
    -DCMAKE_CXX_FLAGS_DEBUG="-g -O0 -DDEBUG" \
    -DQt6_ROOT="$HOME/Qt/6.10.0/ios" \
    -DUSE_VULKAN=ON \
    -DUSE_SDL=ON

# Build
cmake --build build-ios-debug --config Debug
```

### Enable Debug Logging

Add compile definitions for verbose logging:

```cmake
# In CMakeLists.txt or via command line
-DRPCS3_DEBUG=1
-DENABLE_DEBUG_LOG=1
```

### Install on Device

```bash
# Via Xcode
open build-ios-debug/rpcs3.xcodeproj
# Select your device, then Run (⌘R)

# Via command line (requires device connected)
ios-deploy --debug --bundle build-ios-debug/Debug-iphoneos/rpcs3.app
```

## LLDB Debugging

### Attach LLDB to Running App

#### Method 1: Via Xcode

1. **Launch RPCS3 on device**
2. **In Xcode:**
   ```
   Debug > Attach to Process by PID or Name...
   Type: rpcs3
   Click Attach
   ```

3. **Set breakpoints:**
   ```
   ⌘\ on any line in source
   Or manually: (lldb) br set -f RSXThread.cpp -l 500
   ```

#### Method 2: Command Line LLDB

```bash
# Find device UDID
idevice_id -l

# Start debugserver on device (requires jailbreak or dev image)
debugserver *:6666 --attach=rpcs3

# Connect from Mac
lldb
(lldb) process connect connect://[DEVICE_IP]:6666
```

### Common LLDB Commands

#### Breakpoints

```lldb
# Set breakpoint at function
(lldb) br set -n main
(lldb) br set -n GSRender::begin_frame

# Set breakpoint at file:line
(lldb) br set -f PPUThread.cpp -l 234

# Set conditional breakpoint
(lldb) br set -n execute_ppu_opcode -c "opcode == 0x44000002"

# List breakpoints
(lldb) br list

# Delete breakpoint
(lldb) br delete 1

# Disable/Enable
(lldb) br disable 1
(lldb) br enable 1
```

#### Execution Control

```lldb
# Continue execution
(lldb) continue (or 'c')

# Step over
(lldb) next (or 'n')

# Step into
(lldb) step (or 's')

# Step out
(lldb) finish

# Run until line
(lldb) thread until 500
```

#### Inspection

```lldb
# Print variable
(lldb) p variable_name
(lldb) p/x opcode      # Print as hex
(lldb) p/t flags       # Print as binary

# Print object
(lldb) po object_name

# Examine memory
(lldb) x/16xb 0x12345678    # 16 bytes as hex
(lldb) memory read -s4 -fx -c10 address  # 10 x 4-byte values

# Backtrace
(lldb) bt
(lldb) bt all          # All threads

# Frame info
(lldb) frame info
(lldb) frame variable  # Show all local variables

# Thread info
(lldb) thread list
(lldb) thread select 2
(lldb) thread backtrace
```

#### Watchpoints

```lldb
# Watch variable
(lldb) watchpoint set variable var_name

# Watch memory address
(lldb) watchpoint set expression -- 0x12345678

# List watchpoints
(lldb) watchpoint list

# Delete watchpoint
(lldb) watchpoint delete 1
```

### Debug Specific Components

#### PPU (PowerPC) Debugging

```lldb
# Break on PPU instruction execution
(lldb) br set -n ppu_interpreter_fast::*
(lldb) br set -n PPUThread::cpu_task

# Inspect PPU state
(lldb) p cpu->gpr[3]           # GPR register 3
(lldb) p cpu->cr.cr            # Condition register
(lldb) p cpu->pc               # Program counter

# Dump PPU context
(lldb) p *cpu
```

#### SPU Debugging

```lldb
# Break on SPU execution
(lldb) br set -n SPUThread::cpu_work

# Inspect SPU state
(lldb) p spu->gpr[10]._u32[0]
(lldb) p spu->pc

# Watch SPU memory access
(lldb) watchpoint set expression -s 4 -- spu->ls + 0x1000
```

#### RSX (Graphics) Debugging

```lldb
# Break on RSX commands
(lldb) br set -n RSXThread::on_task
(lldb) br set -n VKGSRender::begin

# Inspect RSX state
(lldb) p rsx->ctrl->get
(lldb) p rsx->iomap_table

# Watch framebuffer updates
(lldb) br set -n VKGSRender::flip
```

### Script LLDB

Create `.lldbinit` for common commands:

```python
# ~/.lldbinit
command script import ~/rpcs3_lldb_helpers.py

# Aliases
command alias bm breakpoint set -n
command alias bc breakpoint clear
command alias bd breakpoint disable
command alias be breakpoint enable

# RPCS3-specific commands
command alias ppu_regs script print_ppu_registers()
command alias spu_regs script print_spu_registers()
```

Example helper script (`rpcs3_lldb_helpers.py`):

```python
import lldb

def print_ppu_registers():
    """Print PPU register state"""
    frame = lldb.debugger.GetSelectedTarget().GetProcess().GetSelectedThread().GetSelectedFrame()
    cpu = frame.FindVariable("cpu")
    if cpu.IsValid():
        print("PPU Registers:")
        for i in range(32):
            gpr = cpu.GetChildMemberWithName(f"gpr[{i}]")
            print(f"r{i}: {gpr.GetValue()}")
```

## Xcode Instruments

### Launch Instruments

```bash
# From Xcode
Product > Profile (⌘I)

# Select instrument template:
# - Time Profiler (CPU performance)
# - Allocations (memory usage)
# - Leaks (memory leaks)
# - Energy Log (battery usage)
# - Metal System Trace (GPU)
```

### Time Profiler

**Profile CPU usage:**

1. **Select Time Profiler template**
2. **Click Record** (red button)
3. **Run RPCS3 and load a game**
4. **Stop recording after representative workload**

**Analyze results:**
```
- Call Tree: Sort by "Self Time" to find hotspots
- Expand to see call stacks
- Double-click functions to jump to source
- Filter by "RPCS3" to exclude system code
```

**Look for:**
- High CPU usage in specific functions
- Excessive time in locks/mutexes (contention)
- Unexpected system call overhead

### Allocations

**Track memory allocations:**

1. **Select Allocations template**
2. **Record during gameplay**
3. **Take snapshots at key points:**
   ```
   - Mark Generation after game loads
   - Play for a while
   - Mark Generation again
   - Compare growth
   ```

**Analyze:**
```
- Filter by object type (malloc, C++, etc.)
- Sort by Persistent Bytes (still allocated)
- Check "Growth" column for leaks
- Drill into allocation backtraces
```

### Leaks

**Detect memory leaks:**

1. **Select Leaks template**
2. **Instruments automatically checks every 10 seconds**
3. **Red indicators show leaked memory**

**Fix leaks:**
```
- Click leak to see allocation backtrace
- Check if objects are properly released
- Verify smart pointers are used correctly
- Look for retained cycles
```

### Metal System Trace

**Profile GPU performance:**

1. **Select Metal System Trace**
2. **Record during gameplay**

**Analyze:**
```
Timeline view shows:
- CPU/GPU overlap (good: GPU busy while CPU prepares next frame)
- GPU utilization %
- Command buffer submission rate
- Shader compilation stalls

Bottleneck analysis:
- "CPU Bound": GPU waiting for CPU to submit work
- "GPU Bound": CPU waiting for GPU to finish
- "Memory Bound": Texture/buffer bandwidth saturated
```

**Common issues:**
```
- Excessive draw calls: Batch geometry
- Shader compilation hitches: Use shader cache
- Large texture uploads: Stream or compress textures
- Frequent synchronization: Reduce fence waits
```

### Energy Log

**Optimize battery usage:**

1. **Select Energy Log template**
2. **Record typical gameplay session**

**Metrics:**
```
- CPU Energy: High = aggressive CPU usage
- GPU Energy: High = rendering overhead
- Networking: Check RPCN traffic
- Display: Brightness impact

Recommendations:
- Reduce frame rate cap for less demanding games
- Lower resolution scale on battery
- Optimize shader compilation strategy
```

## Console Logging

### Access Logs on Device

#### Method 1: Via Xcode

```
Window > Devices and Simulators
Select device > View Device Logs
Filter by process: rpcs3
```

#### Method 2: Via Console.app

```
Open Console.app on Mac
Select iOS device from sidebar
Filter: process:rpcs3
```

#### Method 3: Command Line

```bash
# Real-time logs
idevicesyslog | grep rpcs3

# Save to file
idevicesyslog | grep rpcs3 > rpcs3_log.txt
```

### RPCS3 Log Levels

Configure in code or via environment:

```cpp
// In RPCS3 code
#ifdef DEBUG
    #define LOG_LEVEL_TRACE
#endif

// Log macros
LOG_TRACE(HLE, "Function called");
LOG_NOTICE(RSX, "Frame %d rendered", frame_num);
LOG_WARNING(PPU, "Unusual opcode: 0x%08x", opcode);
LOG_ERROR(SPU, "SPU crash at 0x%04x", pc);
```

### Custom Log Categories

Enable specific subsystem logging:

```cpp
// In rpcs3/Emu/system_config.h
cfg::_bool log_ppu{"PPU", false};
cfg::_bool log_spu{"SPU", false};
cfg::_bool log_rsx{"RSX", false};
cfg::_bool log_hle{"HLE", false};
cfg::_bool log_audio{"Audio", false};
```

Enable via config file or UI:
```
Settings > Advanced > Logging
[x] PPU
[x] RSX
[ ] SPU (very verbose)
```

### Log Output Formatting

For better readability:

```cpp
// Timestamp, thread ID, category, level, message
[00:01:23.456] [0x12345678] [RSX] INFO: Frame buffer created
[00:01:23.789] [0x87654321] [PPU] WARN: Unimplemented syscall 0x100
```

Filter in Console.app:
```
category:RSX AND level:ERROR
```

## Crash Reports

### Accessing Crash Logs

iOS automatically generates crash reports:

#### Via Xcode

```
Window > Devices and Simulators
Select device > View Device Logs
Filter: rpcs3
Look for ".crash" files
```

#### Via Settings (on device)

```
Settings > Privacy > Analytics & Improvements
Analytics Data > rpcs3-[date].crash
Tap to view, use Share to export
```

#### Symbolication

Crash logs need symbols to be readable:

```bash
# Xcode auto-symbolicates if build artifacts are available
# Manual symbolication:
symbolicatecrash rpcs3.crash rpcs3.app.dSYM > rpcs3_symbolicated.crash
```

### Analyzing Crashes

**Crash report sections:**

```
Exception Type: EXC_BAD_ACCESS (SIGSEGV)
Exception Codes: KERN_INVALID_ADDRESS
Crashed Thread: 3

Thread 3 Crashed:
0   rpcs3                   0x100234abc PPUThread::exec() + 123
1   rpcs3                   0x100235def ppu_thread_task + 456
2   libsystem_pthread.dylib 0x1a3b4c5d6 _pthread_start + 789
```

**Common crash types:**

- **EXC_BAD_ACCESS (SIGSEGV)**: Null pointer / invalid memory access
- **EXC_BAD_INSTRUCTION**: Illegal instruction (JIT issue on non-jailbroken)
- **EXC_BREAKPOINT**: Assertion failure or explicit trap
- **SIGABRT**: Unhandled C++ exception
- **0xdead10cc**: App killed by iOS (memory pressure)

### Enable Crash Analytics

Add to Info.plist:

```xml
<key>ITSAppUsesNonExemptEncryption</key>
<false/>
```

This allows symbolicated crash reports to be sent to App Store Connect (if distributed via TestFlight).

## Performance Profiling

### Frame Time Analysis

Use RPCS3's built-in overlay:

```cpp
// Enable in Settings > Debug > Show Performance Overlay
// Shows:
// - FPS
// - Frame time (ms)
// - CPU usage per thread
// - GPU time
```

### CPU Profiling

Identify bottlenecks:

```lldb
# Sample all threads for 10 seconds
(lldb) process interrupt
(lldb) thread backtrace all > backtrace_snapshot.txt

# Or use Instruments Time Profiler (recommended)
```

### GPU Profiling

#### Enable Metal Frame Capture

In Xcode scheme:

```
Edit Scheme > Run > Options
Metal API Validation: Enabled
GPU Frame Capture: Metal
```

During run, click Camera icon to capture frame:
```
- View all draw calls
- Inspect pipeline state
- Check texture contents
- Analyze shader performance
```

#### Shader Performance

Check shader compile time:

```cpp
// In VKGSRender.cpp or Metal backend
auto start = std::chrono::high_resolution_clock::now();
// Compile shader
auto end = std::chrono::high_resolution_clock::now();
LOG_NOTICE(RSX, "Shader compiled in %d ms", 
    std::chrono::duration_cast<std::chrono::milliseconds>(end - start).count());
```

Use offline shader compiler for analysis:

```bash
xcrun metal -c shader.metal -o shader.air
xcrun metallib shader.air -o shader.metallib
```

## Memory Debugging

### Enable Address Sanitizer (ASan)

```bash
# Configure with ASan
cmake -B build-ios-asan \
    -G Xcode \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_CXX_FLAGS="-fsanitize=address -fno-omit-frame-pointer" \
    ...

# Run - will catch:
# - Use-after-free
# - Heap buffer overflow
# - Stack buffer overflow
# - Use-after-return
```

**Note**: ASan significantly increases memory usage (~3x) and may not work on non-jailbroken iOS due to memory limits.

### Memory Pressure Monitoring

Add to RPCS3 code:

```objc
// Check memory warnings
[[NSNotificationCenter defaultCenter] 
    addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
    object:nil 
    queue:nil 
    usingBlock:^(NSNotification *note) {
        LOG_WARNING(SYS, "iOS memory warning received!");
        // Clear caches, reduce texture quality, etc.
    }];
```

### Heap Profiling

Use Instruments Allocations to find:

```
- Large allocations (>1MB)
- Allocation churn (frequent alloc/free)
- Fragmentation (many small allocations)
```

Optimize:
```cpp
// Use memory pools for frequent allocations
// Reserve vector capacity upfront
std::vector<u8> buffer;
buffer.reserve(expected_size);

// Reuse buffers instead of reallocating
static thread_local std::vector<u8> temp_buffer;
```

## GPU Debugging

### Metal Validation

Enable in scheme:

```
Edit Scheme > Run > Diagnostics
[x] Metal API Validation
[x] Metal Shader Validation
```

This catches:
- Invalid Metal API usage
- Shader errors
- Resource hazards (reading texture being written)
- Synchronization issues

### GPU Hang Debugging

If GPU hangs (device freezes):

1. **Enable GPU breakpoints in Metal debugger**
   ```
   Capture frame > Select draw call > Debug
   Step through shader execution
   ```

2. **Check command buffer errors**
   ```objc
   [commandBuffer addCompletedHandler:^(id<MTLCommandBuffer> cb) {
       if (cb.error) {
           NSLog(@"GPU Error: %@", cb.error);
       }
   }];
   ```

3. **Reduce draw calls** to isolate problematic command

### Shader Debugging

Debug Metal shaders:

```metal
// Add debug output to shader
fragment float4 fragment_shader(VertexOut in [[stage_in]]) {
    #ifdef DEBUG
        return float4(1.0, 0.0, 0.0, 1.0); // Red for debugging
    #endif
    
    // Normal shader code
}
```

Or use Metal Debugger:
```
1. Capture frame
2. Select fragment shader pass
3. Click "Debug" 
4. Step through shader line-by-line
5. Inspect variables
```

## Debugging Tips

### JIT Debugging (iOS Restrictions)

Since iOS restricts JIT:

```cpp
#ifdef TARGET_OS_IPHONE
    // Fall back to interpreter if JIT unavailable
    if (!has_jit_permission()) {
        LOG_WARNING(PPU, "JIT unavailable, using interpreter");
        use_ppu_interpreter();
    }
#endif
```

Test JIT availability:

```cpp
bool has_jit_permission() {
    void* page = mmap(nullptr, 4096, PROT_READ | PROT_WRITE | PROT_EXEC,
                      MAP_PRIVATE | MAP_ANONYMOUS | MAP_JIT, -1, 0);
    if (page == MAP_FAILED) {
        return false;
    }
    munmap(page, 4096);
    return true;
}
```

### Remote Debugging

For untethered debugging:

1. **Enable network debugging:**
   ```
   Xcode > Product > Scheme > Edit Scheme > Run
   [x] Debug executable remotely
   ```

2. **Connect device to same Wi-Fi**

3. **In Xcode:** Debug > Attach to Process by PID or Name

### Performance Testing

Create automated tests:

```cpp
// Benchmark PPU execution
void benchmark_ppu() {
    auto start = std::chrono::high_resolution_clock::now();
    
    // Execute 1M instructions
    for (int i = 0; i < 1000000; i++) {
        ppu->execute_instruction();
    }
    
    auto end = std::chrono::high_resolution_clock::now();
    auto duration = std::chrono::duration_cast<std::chrono::milliseconds>(end - start);
    
    LOG_NOTICE(TEST, "PPU: %d MIPS", 1000 / duration.count());
}
```

### Common Debugging Scenarios

**Game crashes on boot:**
```lldb
(lldb) br set -n main
(lldb) br set -n Emulator::Load
(lldb) br set -n sys_initialize_tls
# Run until crash, examine backtrace
```

**Graphics glitches:**
```
1. Capture Metal frame (Xcode camera icon)
2. Inspect draw call outputs
3. Check shader inputs (textures, uniforms)
4. Verify blend/depth state
```

**Audio crackling:**
```
- Check audio buffer size (Settings > Audio > Buffer Duration)
- Monitor audio thread in Time Profiler
- Ensure audio callback doesn't block
- Verify sample rate matches game
```

**Low FPS:**
```
- Profile with Instruments Time Profiler
- Check if CPU or GPU bound (Metal System Trace)
- Reduce resolution if GPU bound
- Optimize hotspot if CPU bound
```

## Resources

- [Apple LLDB Documentation](https://lldb.llvm.org)
- [Xcode Instruments Guide](https://developer.apple.com/documentation/instruments)
- [Metal Debugging Guide](https://developer.apple.com/documentation/metal/debugging)
- [iOS Performance Tuning](https://developer.apple.com/documentation/xcode/improving-your-app-s-performance)
