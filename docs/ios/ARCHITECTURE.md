# RPCS3 iOS Architecture Overview

Comprehensive architectural documentation for RPCS3's iOS port, detailing the Metal backend, input/audio adapters, and UI shell.

## Table of Contents
- [System Architecture](#system-architecture)
- [Metal Backend](#metal-backend)
- [Input System](#input-system)
- [Audio System](#audio-system)
- [UI Shell](#ui-shell)
- [Memory Management](#memory-management)
- [Threading Model](#threading-model)
- [Platform Abstraction](#platform-abstraction)

## System Architecture

### High-Level Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                          iOS Application Layer                        │
│                     (UIKit / SwiftUI Integration)                     │
└────────────────────────────────┬──────────────────────────────────────┘
                                 │
┌────────────────────────────────▼──────────────────────────────────────┐
│                          RPCS3 Qt Frontend                             │
│                  (Game Library, Settings, Debugger UI)                 │
└────────────┬──────────────┬──────────────┬─────────────┬──────────────┘
             │              │              │             │
    ┌────────▼───────┐ ┌───▼────────┐ ┌──▼─────┐ ┌────▼──────┐
    │  Input System  │ │   Audio    │ │Graphics│ │ File I/O  │
    │   (SDL/HID)    │ │ (FAudio/   │ │(Vulkan)│ │ (Sandbox) │
    │                │ │  Cubeb)    │ │        │ │           │
    └────────┬───────┘ └───┬────────┘ └──┬─────┘ └────┬──────┘
             │             │              │            │
┌────────────▼─────────────▼──────────────▼────────────▼──────────────┐
│                      RPCS3 Emulation Core                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────────┐   │
│  │ PPU Thread   │  │ SPU Threads  │  │    RSX Thread            │   │
│  │ (PowerPC)    │  │ (Cell SPE)   │  │    (Graphics)            │   │
│  │              │  │              │  │                          │   │
│  │ ┌──────────┐ │  │ ┌──────────┐ │  │ ┌──────────────────────┐ │   │
│  │ │Interpreter│◄┼──┼─┤Interpreter│ │  │ │  Command Buffer      │ │   │
│  │ │or         │ │  │ │or         │ │  │ │  Processor           │ │   │
│  │ │Recompiler│ │  │ │Recompiler│ │  │ └──────────┬───────────┘ │   │
│  │ │(LLVM/    │ │  │ │(LLVM/    │ │  │            │             │   │
│  │ │ ASMJIT)  │ │  │ │ ASMJIT)  │ │  │            ▼             │   │
│  │ └──────────┘ │  │ └──────────┘ │  │ ┌──────────────────────┐ │   │
│  │              │  │              │  │ │  Vulkan Backend      │ │   │
│  └──────┬───────┘  └──────┬───────┘  │ │  (VKGSRender)        │ │   │
│         │                 │          │ └──────────┬───────────┘ │   │
│         │                 │          └────────────┼─────────────┘   │
│         └────────┬────────┘                       │                 │
│                  │                                │                 │
│         ┌────────▼──────────────────┐             │                 │
│         │   Virtual Memory Manager   │             │                 │
│         │   (PS3 Address Space)      │             │                 │
│         └────────────────────────────┘             │                 │
└────────────────────────────────────────────────────┼─────────────────┘
                                                     │
┌────────────────────────────────────────────────────▼─────────────────┐
│                           MoltenVK Layer                              │
│                   (Vulkan to Metal Translation)                       │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │  • Command Buffer Translation (VkCommandBuffer → MTLCommands) │   │
│  │  • Descriptor Set Mapping (VkDescriptorSet → MTLArguments)    │   │
│  │  • Pipeline State Translation (VkPipeline → MTLRenderPipeline)│   │
│  │  • Memory Management (VkDeviceMemory → MTLBuffer/MTLTexture)  │   │
│  │  • Synchronization (VkFence/VkSemaphore → MTLFence/Events)    │   │
│  └──────────────────────────────────────────────────────────────┘   │
└────────────────────────────────────────────────────┬─────────────────┘
                                                     │
┌────────────────────────────────────────────────────▼─────────────────┐
│                            iOS Metal API                              │
│                   (GPU Command Submission & Execution)                │
└────────────────────────────────────────────────────┬─────────────────┘
                                                     │
                                            ┌────────▼──────────┐
                                            │  Apple GPU (A-   │
                                            │  series Silicon) │
                                            └──────────────────┘
```

### Component Responsibilities

#### 1. iOS Application Layer
- UIKit/SwiftUI integration for iOS-native UI elements
- App lifecycle management (background/foreground transitions)
- System integration (notifications, intents, widgets)

#### 2. Qt Frontend
- Cross-platform UI framework
- Game library management
- Configuration dialogs
- Debugging tools (disassembler, memory viewer, etc.)

#### 3. Emulation Core
- **PPU Thread**: Emulates PS3's PowerPC Processor Unit
- **SPU Threads**: Emulates 6 Synergistic Processor Elements
- **RSX Thread**: Emulates PS3's NVIDIA RSX 'Reality Synthesizer'
- **Memory Manager**: Manages 512MB PS3 virtual address space

#### 4. Platform Abstraction
- Input: SDL3, HID, touch screen
- Audio: FAudio (XAudio2 emulation), Cubeb (CoreAudio)
- Graphics: Vulkan API → MoltenVK → Metal
- Storage: iOS sandbox file system

## Metal Backend

### Vulkan to Metal Translation Flow

```
┌─────────────────────────────────────────────────────────────────────┐
│                        RPCS3 RSX Emulation                           │
│  (Processes PS3 GPU commands from games)                             │
└──────────────────────────────┬──────────────────────────────────────┘
                               │ Emits Vulkan calls
                               ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       VKGSRender (Vulkan Backend)                    │
│                                                                       │
│  ┌────────────────┐  ┌────────────────┐  ┌──────────────────────┐  │
│  │ Texture Cache  │  │ Vertex Buffers │  │ Render Targets       │  │
│  │ - Format conv. │  │ - Stream decode│  │ - Surface management │  │
│  │ - Upload       │  │ - Upload       │  │ - Resolve MSAA       │  │
│  └────────┬───────┘  └───────┬────────┘  └──────────┬───────────┘  │
│           │                  │                       │              │
│           └──────────────────┼───────────────────────┘              │
│                              │                                      │
│           ┌──────────────────▼───────────────────┐                  │
│           │   Vulkan Command Buffer Builder      │                  │
│           │  - vkCmdDraw, vkCmdDrawIndexed       │                  │
│           │  - vkCmdCopyImage, vkCmdBlitImage    │                  │
│           │  - vkCmdPipelineBarrier              │                  │
│           │  - vkCmdBindPipeline                 │                  │
│           └──────────────────┬───────────────────┘                  │
│                              │                                      │
└──────────────────────────────┼──────────────────────────────────────┘
                               │ Vulkan API Calls
                               ▼
┌─────────────────────────────────────────────────────────────────────┐
│                           MoltenVK                                   │
│                                                                       │
│  ┌────────────────────────────────────────────────────────────┐     │
│  │                   Command Translation                       │     │
│  │  ┌──────────────────────────────────────────────────────┐  │     │
│  │  │ vkCmdDraw           → MTLRenderCommandEncoder        │  │     │
│  │  │                       - setVertexBuffer              │  │     │
│  │  │                       - setFragmentTexture           │  │     │
│  │  │                       - drawPrimitives               │  │     │
│  │  └──────────────────────────────────────────────────────┘  │     │
│  │  ┌──────────────────────────────────────────────────────┐  │     │
│  │  │ vkCmdCopyImage      → MTLBlitCommandEncoder          │  │     │
│  │  │                       - copyFromTexture:toTexture:   │  │     │
│  │  └──────────────────────────────────────────────────────┘  │     │
│  │  ┌──────────────────────────────────────────────────────┐  │     │
│  │  │ vkCmdPipelineBarrier→ MTLFence / Memory barriers     │  │     │
│  │  └──────────────────────────────────────────────────────┘  │     │
│  └────────────────────────────────────────────────────────────┘     │
│                                                                       │
│  ┌────────────────────────────────────────────────────────────┐     │
│  │                    Resource Management                      │     │
│  │  VkDeviceMemory    → MTLBuffer / MTLTexture                │     │
│  │  VkBuffer          → MTLBuffer                             │     │
│  │  VkImage           → MTLTexture                            │     │
│  │  VkSampler         → MTLSamplerState                       │     │
│  │  VkPipeline        → MTLRenderPipelineState                │     │
│  │  VkShaderModule    → MTLLibrary / MTLFunction              │     │
│  └────────────────────────────────────────────────────────────┘     │
│                                                                       │
│  ┌────────────────────────────────────────────────────────────┐     │
│  │                    Shader Translation                       │     │
│  │  ┌──────────────────────────────────────────────────────┐  │     │
│  │  │ SPIR-V (Vulkan shaders)                              │  │     │
│  │  └────────────────────┬─────────────────────────────────┘  │     │
│  │                       │ SPIRV-Cross                         │     │
│  │                       ▼                                     │     │
│  │  ┌──────────────────────────────────────────────────────┐  │     │
│  │  │ MSL (Metal Shading Language)                         │  │     │
│  │  │  - Vertex shader                                     │  │     │
│  │  │  - Fragment shader                                   │  │     │
│  │  │  - Compute shader                                    │  │     │
│  │  └────────────────────┬─────────────────────────────────┘  │     │
│  │                       │ Metal compiler                      │     │
│  │                       ▼                                     │     │
│  │  ┌──────────────────────────────────────────────────────┐  │     │
│  │  │ MTLLibrary (compiled Metal GPU code)                 │  │     │
│  │  └──────────────────────────────────────────────────────┘  │     │
│  └────────────────────────────────────────────────────────────┘     │
└──────────────────────────────────┬────────────────────────────────────┘
                                   │ Metal API Calls
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│                            Metal API                                 │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐  │
│  │ MTLCommandQueue  │  │ MTLCommandBuffer │  │ MTLDevice        │  │
│  │ - submit         │  │ - commit         │  │ - GPU access     │  │
│  └──────────────────┘  └──────────────────┘  └──────────────────┘  │
└──────────────────────────────────┬────────────────────────────────────┘
                                   │
                                   ▼
                          ┌──────────────────┐
                          │  Apple GPU (A14+ │
                          │  optimized for   │
                          │  Metal)          │
                          └──────────────────┘
```

### Key Vulkan/Metal Differences Handled by MoltenVK

| Feature | Vulkan | Metal | MoltenVK Solution |
|---------|--------|-------|-------------------|
| **Coordinate System** | Y-down, Z [0,1] | Y-up, Z [-1,1] | Viewport transform |
| **Descriptor Sets** | Explicit sets | Argument buffers | Maps to arg buffers |
| **Geometry Shaders** | Supported | Not supported | Converted to compute |
| **Tessellation** | Supported | Compute-based | Pipeline translation |
| **Multiple Render Targets** | Flexible | Limited attachments | Uses layered rendering |
| **Texture Formats** | Many formats | Subset | Software conversion |

### Graphics Pipeline

```
┌──────────────────────────────────────────────────────────────┐
│                     RPCS3 Graphics Pipeline                   │
└──────────────────────────────┬───────────────────────────────┘
                               │
        ┌──────────────────────┼──────────────────────┐
        │                      │                      │
        ▼                      ▼                      ▼
┌──────────────┐      ┌───────────────┐     ┌──────────────┐
│  RSX Command │      │ Vertex Buffer │     │   Texture    │
│   Decoder    │      │   Management  │     │    Cache     │
└──────┬───────┘      └───────┬───────┘     └──────┬───────┘
       │                      │                     │
       │     ┌────────────────┼─────────────────┐   │
       │     │                │                 │   │
       ▼     ▼                ▼                 ▼   ▼
┌──────────────────────────────────────────────────────────────┐
│              Vulkan Render Pass Construction                  │
│                                                               │
│  1. Begin Render Pass                                         │
│     - Set render targets (color + depth/stencil)              │
│     - Clear values                                            │
│                                                               │
│  2. Bind Pipeline State                                       │
│     - Shaders (vertex + fragment)                             │
│     - Blend/depth/stencil state                               │
│     - Rasterization state                                     │
│                                                               │
│  3. Bind Resources                                            │
│     - Vertex buffers (position, normal, texcoord, etc.)       │
│     - Index buffers                                           │
│     - Uniform buffers (transform matrices, material params)   │
│     - Textures & samplers                                     │
│                                                               │
│  4. Draw Commands                                             │
│     - vkCmdDrawIndexed / vkCmdDraw                            │
│                                                               │
│  5. End Render Pass                                           │
└──────────────────────┬───────────────────────────────────────┘
                       │ Vulkan Command Buffer
                       ▼
┌──────────────────────────────────────────────────────────────┐
│                    MoltenVK Translation                       │
│                                                               │
│  Render Pass → MTLRenderPassDescriptor                        │
│              → MTLRenderCommandEncoder                        │
│                                                               │
│  Pipeline    → MTLRenderPipelineState                         │
│              → MTLDepthStencilState                           │
│                                                               │
│  Resources   → setVertexBuffer:offset:atIndex:                │
│              → setFragmentTexture:atIndex:                    │
│              → setFragmentSamplerState:atIndex:               │
│                                                               │
│  Draw        → drawIndexedPrimitives:indexCount:...           │
└──────────────────────┬───────────────────────────────────────┘
                       │ Metal Commands
                       ▼
┌──────────────────────────────────────────────────────────────┐
│                  Metal Command Submission                     │
│                                                               │
│  1. [encoder endEncoding]                                     │
│  2. [commandBuffer presentDrawable:drawable]                  │
│  3. [commandBuffer commit]                                    │
│                                                               │
│  → GPU executes asynchronously                                │
│  → Callback on completion                                     │
└──────────────────────────────────────────────────────────────┘
```

### Shader Compilation Pipeline

```
PS3 Game                RSX Shader Binary (GPU-specific)
   │
   ▼
┌────────────────────────────────────────────────────┐
│           RPCS3 Shader Decompiler                  │
│  - Parse RSX shader binary                         │
│  - Reconstruct high-level shader logic             │
│  - Output GLSL-like intermediate representation    │
└─────────────────────┬──────────────────────────────┘
                      │
                      ▼
┌────────────────────────────────────────────────────┐
│           GLSL Compiler (glslang)                  │
│  - Parse GLSL shader source                        │
│  - Optimize                                        │
│  - Generate SPIR-V bytecode                        │
└─────────────────────┬──────────────────────────────┘
                      │ SPIR-V (Vulkan shader format)
                      ▼
┌────────────────────────────────────────────────────┐
│           MoltenVK SPIRV-Cross                     │
│  - Parse SPIR-V                                    │
│  - Translate Vulkan semantics to Metal semantics   │
│  - Generate Metal Shading Language (MSL) source    │
│                                                    │
│  Transformations:                                  │
│  • Vertex input layout remapping                   │
│  • Descriptor set → argument buffer mapping        │
│  • Coordinate system adjustments                   │
│  • Texture format conversions                      │
│  • Atomic operations translation                   │
└─────────────────────┬──────────────────────────────┘
                      │ MSL (Metal shader source)
                      ▼
┌────────────────────────────────────────────────────┐
│           Metal Compiler (runtime)                 │
│  - Parse MSL source                                │
│  - Optimize for Apple GPU architecture             │
│  - Generate native GPU machine code                │
└─────────────────────┬──────────────────────────────┘
                      │ Compiled GPU code
                      ▼
┌────────────────────────────────────────────────────┐
│           Shader Cache                             │
│  - Store compiled shaders on disk                  │
│  - Key: Hash of original RSX shader                │
│  - Value: Compiled MTLLibrary + metadata           │
│  - Persist across app launches                     │
└────────────────────────────────────────────────────┘
```

## Input System

### Input Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                       iOS Input Sources                              │
├──────────────┬─────────────────┬──────────────────┬─────────────────┤
│ Touch Screen │ MFi Controllers │ Bluetooth        │ External        │
│              │ (GCController)  │ (DualShock/Xbox) │ (USB/Keyboard)  │
└──────┬───────┴────────┬────────┴────────┬─────────┴──────┬──────────┘
       │                │                 │                │
       ▼                ▼                 ▼                ▼
┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐
│  UITouch    │  │GCController │  │ HID Device  │  │  IOKit/     │
│  Events     │  │   API       │  │   API       │  │  CoreBluet. │
└──────┬──────┘  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘
       │                │                 │                │
       └────────────────┼─────────────────┼────────────────┘
                        │                 │
                        ▼                 ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    RPCS3 Input Abstraction Layer                     │
│                                                                       │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐  │
│  │ Touch Handler    │  │  SDL3 Handler    │  │  HID Handler     │  │
│  │                  │  │  (MFi, Bluetooth)│  │  (DS4, DualSense)│  │
│  │ - Virtual D-pad  │  │  - Button map    │  │  - LED control   │  │
│  │ - Virtual sticks │  │  - Axis mapping  │  │  - Touchpad      │  │
│  │ - Overlay UI     │  │  - Rumble        │  │  - Motion sensors│  │
│  └────────┬─────────┘  └────────┬─────────┘  └────────┬─────────┘  │
│           │                     │                      │            │
│           └─────────────────────┼──────────────────────┘            │
│                                 │                                   │
│                     ┌───────────▼──────────┐                        │
│                     │  Pad Handler Thread  │                        │
│                     │  - Poll inputs       │                        │
│                     │  - Apply profiles    │                        │
│                     │  - Deadzone filter   │                        │
│                     └───────────┬──────────┘                        │
└─────────────────────────────────┼───────────────────────────────────┘
                                  │
                                  ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    PS3 Controller Emulation                          │
│                                                                       │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │                    DualShock 3 State                           │ │
│  │  ┌──────────────────────────────────────────────────────────┐ │ │
│  │  │ Buttons: □ △ ○ ✕ L1 L2 R1 R2 Start Select PS L3 R3      │ │ │
│  │  │ D-Pad: Up, Down, Left, Right                             │ │ │
│  │  │ Analog Sticks: Left (X,Y), Right (X,Y)                   │ │ │
│  │  │ Pressure: L2, R2 (analog triggers)                       │ │ │
│  │  │ Motion: Accelerometer (X,Y,Z), Gyroscope (X,Y,Z)         │ │ │
│  │  └──────────────────────────────────────────────────────────┘ │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                                                       │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │                    Rumble/Haptics                              │ │
│  │  PS3 Rumble → iOS Haptic Engine                               │ │
│  │  - Large motor → Heavy haptic                                 │ │
│  │  - Small motor → Light haptic                                 │ │
│  └────────────────────────────────────────────────────────────────┘ │
└──────────────────────────────────┬────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      PS3 Game Receives Input                         │
│                   (via cellPad* system calls)                        │
└─────────────────────────────────────────────────────────────────────┘
```

### Touch Controls Implementation

```
┌─────────────────────────────────────────────────────────────────────┐
│                    Screen Layout (Landscape)                         │
│                                                                       │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │                                                               │  │
│  │  [L2]                    GAME VIEW                      [R2]  │  │
│  │  [L1]                                                   [R1]  │  │
│  │                                                               │  │
│  │  ╔═══╗                                              △         │  │
│  │  ║ ↑ ║                                         □       ○     │  │
│  │  ║←+→║    [SELECT] [START]                         ✕         │  │
│  │  ║ ↓ ║                                                       │  │
│  │  ╚═══╝                                                       │  │
│  │                                                               │  │
│  │  ( L )                                              ( R )     │  │
│  │   Analog                                             Analog   │  │
│  │                                                               │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                       │
│  Customizable Elements:                                              │
│  - Position (drag to move)                                           │
│  - Size (pinch to scale)                                             │
│  - Opacity (0-100%)                                                  │
│  - Layout preset (DS3, Compact, Xbox-style, etc.)                    │
└─────────────────────────────────────────────────────────────────────┘

Touch Event Processing:
┌─────────────────────────────────────────────────────────────────────┐
│ UITouchesBeganfunction                                               │
│  1. Detect touch location                                            │
│  2. Hit test against button regions                                  │
│  3. If button: Register as pressed                                   │
│  4. If analog stick: Begin drag tracking                             │
│                                                                       │
│ UITouchesMoved:                                                      │
│  1. Update analog stick position (relative to center)                │
│  2. Calculate magnitude & direction                                  │
│  3. Apply deadzone filtering                                         │
│                                                                       │
│ UITouchesEnded:                                                      │
│  1. Release button                                                   │
│  2. Reset analog stick to center                                     │
│                                                                       │
│ Haptic Feedback:                                                     │
│  - Button press: UIImpactFeedbackGenerator (light)                   │
│  - Analog move: UISelectionFeedbackGenerator (subtle)                │
└─────────────────────────────────────────────────────────────────────┘
```

## Audio System

### Audio Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                      PS3 Audio Subsystems                            │
├─────────────────────────────────┬───────────────────────────────────┤
│       cellAudio                 │         cellAudioOut              │
│  (main audio library)           │    (audio output control)         │
└────────────┬────────────────────┴──────────────┬────────────────────┘
             │                                   │
             └────────────────┬──────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    RPCS3 Audio Backend                               │
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │              Audio Mixer / Resampler                         │   │
│  │  - Mix multiple audio streams (up to 8 ports)                │   │
│  │  - Resample: 48kHz (PS3) → 48kHz (iOS)                       │   │
│  │  - Format conversion: float32 ↔ int16                        │   │
│  │  - Volume control & normalization                            │   │
│  │  - Surround → Stereo downmix (if needed)                     │   │
│  └────────────────────────────┬─────────────────────────────────┘   │
│                               │                                     │
│                               ▼                                     │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │                  Backend Selection                           │   │
│  │  ┌──────────────┐        ┌──────────────┐                   │   │
│  │  │   FAudio     │   OR   │    Cubeb     │                   │   │
│  │  │  (XAudio2    │        │  (CoreAudio  │                   │   │
│  │  │   emulation) │        │   wrapper)   │                   │   │
│  │  └──────┬───────┘        └──────┬───────┘                   │   │
│  │         │                       │                           │   │
│  └─────────┼───────────────────────┼───────────────────────────┘   │
└────────────┼───────────────────────┼───────────────────────────────┘
             │                       │
             ▼                       ▼
┌─────────────────────────────────────────────────────────────────────┐
│                         iOS CoreAudio                                │
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │              AVAudioSession Configuration                    │   │
│  │  - Category: AVAudioSessionCategoryPlayback                  │   │
│  │  - Mode: AVAudioSessionModeGameChat                          │   │
│  │  - Options: MixWithOthers, AllowBluetoothA2DP               │   │
│  └────────────────────────────┬─────────────────────────────────┘   │
│                               │                                     │
│                               ▼                                     │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │           Audio Unit (Callback-based)                        │   │
│  │                                                              │   │
│  │  render_callback(AudioBufferList *buffers) {                │   │
│  │      // Called periodically by CoreAudio                     │   │
│  │      rpcs3_audio->mix_and_output(buffers);                   │   │
│  │      // Fill buffers with PCM audio data                     │   │
│  │  }                                                           │   │
│  │                                                              │   │
│  │  Buffer size: ~1024-2048 samples (21-43 ms @ 48kHz)          │   │
│  └────────────────────────────┬─────────────────────────────────┘   │
└────────────────────────────────┼─────────────────────────────────────┘
                                 │
                                 ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       iOS Audio Hardware                             │
│  - Built-in speakers                                                 │
│  - Wired headphones (Lightning / 3.5mm)                              │
│  - Bluetooth speakers/headphones                                     │
│  - AirPlay devices                                                   │
└─────────────────────────────────────────────────────────────────────┘
```

### Audio Timing & Synchronization

```
PS3 Audio Thread (emulated):
┌─────────────────────────────────────────────────────────────────────┐
│ While (running) {                                                    │
│   1. Execute audio-related syscalls from game                        │
│   2. Fill audio buffer (256 samples @ 48kHz = ~5.3ms)                │
│   3. Submit buffer to audio port                                     │
│   4. Sleep until next audio period                                   │
│ }                                                                    │
└─────────────────────────────────────────────────────────────────────┘
                              ↓
                    Ring Buffer (circular)
                              ↓
iOS Audio Callback (real-time priority):
┌─────────────────────────────────────────────────────────────────────┐
│ render_callback() {                                                  │
│   1. Check ring buffer fill level                                    │
│   2. If sufficient data: Copy to output buffers                      │
│   3. If underrun: Insert silence (causes audio crackle)              │
│   4. If overrun: Drop samples (causes audio skip)                    │
│                                                                       │
│   Timing adaptation:                                                 │
│   - Time stretching (if enabled): Adjust playback rate ±5%           │
│     to compensate for timing drift                                   │
│   - Dynamic buffer sizing                                            │
│ }                                                                    │
└─────────────────────────────────────────────────────────────────────┘

Latency Breakdown:
┌─────────────────────────────────────────────────────────────────────┐
│ Game audio generation:        ~5 ms  (PS3 audio period)             │
│ Ring buffer:                 ~20 ms  (buffer duration setting)       │
│ iOS audio pipeline:          ~20 ms  (CoreAudio buffer + processing) │
│ Bluetooth (if used):        +100 ms  (A2DP latency)                  │
│ ──────────────────────────────────────────────────────────────────  │
│ Total (wired):               ~45 ms                                  │
│ Total (Bluetooth):          ~145 ms                                  │
└─────────────────────────────────────────────────────────────────────┘
```

## UI Shell

### Qt on iOS Integration

```
┌─────────────────────────────────────────────────────────────────────┐
│                         iOS App Delegate                             │
│                   (UIApplicationDelegate)                            │
│  - App lifecycle (launch, background, foreground)                    │
│  - System events (memory warnings, notifications)                    │
│  - URL schemes (for opening games from Files app)                    │
└──────────────────────────────┬──────────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      Qt Platform Plugin (iOS)                        │
│                       (QIOSIntegration)                              │
│  - Bridges Qt event system with iOS UIKit                            │
│  - Handles window creation, input events, etc.                       │
└──────────────────────────────┬──────────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       RPCS3 Qt Application                           │
│                        (rpcs3qt/main.cpp)                            │
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │              Main Window (game_list_frame)                   │   │
│  │  ┌────────────────────────────────────────────────────────┐  │   │
│  │  │ Menu Bar: File, Emulation, Configuration, Tools        │  │   │
│  │  ├────────────────────────────────────────────────────────┤  │   │
│  │  │ Tool Bar: Play, Pause, Stop, Settings                  │  │   │
│  │  ├────────────────────────────────────────────────────────┤  │   │
│  │  │                                                        │  │   │
│  │  │           Game Library (Grid/List View)                │  │   │
│  │  │                                                        │  │   │
│  │  │  [Game 1]  [Game 2]  [Game 3]                          │  │   │
│  │  │    Icon      Icon      Icon                            │  │   │
│  │  │   Title     Title     Title                            │  │   │
│  │  │                                                        │  │   │
│  │  └────────────────────────────────────────────────────────┘  │   │
│  │                                                              │   │
│  │  iOS Adaptations:                                            │   │
│  │  - Larger touch targets (44pt minimum)                       │   │
│  │  - Swipe gestures for navigation                             │   │
│  │  - Pull-to-refresh for game list                             │   │
│  │  - Haptic feedback for interactions                          │   │
│  └──────────────────────────────────────────────────────────────┘   │
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │              Settings Dialog (settings_dialog)               │   │
│  │  - CPU, GPU, Audio, Input, Network tabs                      │   │
│  │  - iOS-specific: Touch controls, thermal management          │   │
│  └──────────────────────────────────────────────────────────────┘   │
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │              Debugger Windows (debugger_frame)               │   │
│  │  - PPU/SPU disassembly, breakpoints                          │   │
│  │  - Memory viewer, register inspector                         │   │
│  │  - Call stack, thread list                                   │   │
│  │  (Collapsed/hidden on small screens)                         │   │
│  └──────────────────────────────────────────────────────────────┘   │
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │              Game Window (gs_frame)                          │   │
│  │  - Full-screen rendering view                                │   │
│  │  - Metal layer for GPU output                                │   │
│  │  - Touch event overlay (virtual gamepad)                     │   │
│  └──────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘
```

### iOS-Specific UI Enhancements

```
┌─────────────────────────────────────────────────────────────────────┐
│                    iOS-Specific Features                             │
│                                                                       │
│  1. Document Picker Integration                                      │
│     ┌──────────────────────────────────────────────────────────┐    │
│     │  - Import games from Files app, iCloud Drive             │    │
│     │  - Import firmware (PS3UPDAT.PUP)                        │    │
│     │  - Import/export save data                               │    │
│     └──────────────────────────────────────────────────────────┘    │
│                                                                       │
│  2. Share Sheet                                                      │
│     ┌──────────────────────────────────────────────────────────┐    │
│     │  - Share screenshots via AirDrop, Messages, etc.          │    │
│     │  - Export save data                                       │    │
│     └──────────────────────────────────────────────────────────┘    │
│                                                                       │
│  3. Context Menus (3D Touch / Haptic Touch)                          │
│     ┌──────────────────────────────────────────────────────────┐    │
│     │  Long press on game:                                      │    │
│     │  - Play                                                   │    │
│     │  - Configure                                              │    │
│     │  - Manage Save Data                                       │    │
│     │  - Delete                                                 │    │
│     └──────────────────────────────────────────────────────────┘    │
│                                                                       │
│  4. Widgets (iOS 14+)                                                │
│     ┌──────────────────────────────────────────────────────────┐    │
│     │  - Recently played games                                  │    │
│     │  - Quick launch favorite game                             │    │
│     └──────────────────────────────────────────────────────────┘    │
│                                                                       │
│  5. Shortcuts Integration                                            │
│     ┌──────────────────────────────────────────────────────────┐    │
│     │  - Siri: "Launch [Game Name] in RPCS3"                    │    │
│     │  - Automation: Launch game at specific time               │    │
│     └──────────────────────────────────────────────────────────┘    │
│                                                                       │
│  6. Split View / Slide Over (iPad)                                   │
│     ┌──────────────────────────────────────────────────────────┐    │
│     │  - Run RPCS3 alongside other apps                         │    │
│     │  - View guide/walkthrough while playing                   │    │
│     └──────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────┘
```

## Memory Management

### iOS Memory Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                      iOS Memory Layout                               │
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │                     App Memory (Limited)                     │   │
│  │                                                              │   │
│  │  ┌────────────────────────────────────────────────────────┐ │   │
│  │  │ RPCS3 Native Code & Data              (~500 MB)        │ │   │
│  │  │ - Executable, dylibs, Qt framework                     │ │   │
│  │  └────────────────────────────────────────────────────────┘ │   │
│  │                                                              │   │
│  │  ┌────────────────────────────────────────────────────────┐ │   │
│  │  │ PS3 Virtual Memory (512 MB)                            │ │   │
│  │  │ ┌───────────────────────────────────────────────────┐  │ │   │
│  │  │ │ Main RAM (256 MB)                                 │  │ │   │
│  │  │ │ - Game code, data, heap                           │  │ │   │
│  │  │ └───────────────────────────────────────────────────┘  │ │   │
│  │  │ ┌───────────────────────────────────────────────────┐  │ │   │
│  │  │ │ RSX Memory (256 MB)                               │  │ │   │
│  │  │ │ - GPU textures, buffers                           │  │ │   │
│  │  │ └───────────────────────────────────────────────────┘  │ │   │
│  │  └────────────────────────────────────────────────────────┘ │   │
│  │                                                              │   │
│  │  ┌────────────────────────────────────────────────────────┐ │   │
│  │  │ JIT Code Cache (if enabled)            (~200 MB)       │ │   │
│  │  │ - Compiled PPU/SPU code                                │ │   │
│  │  └────────────────────────────────────────────────────────┘ │   │
│  │                                                              │   │
│  │  ┌────────────────────────────────────────────────────────┐ │   │
│  │  │ Shader Cache                          (~500 MB - 2 GB) │ │   │
│  │  │ - Compiled Metal shaders, pipeline states              │ │   │
│  │  └────────────────────────────────────────────────────────┘ │   │
│  │                                                              │   │
│  │  ┌────────────────────────────────────────────────────────┐ │   │
│  │  │ Texture Cache (GPU Memory)             (~300 MB - 1GB) │ │   │
│  │  │ - Uploaded textures, render targets                    │ │   │
│  │  └────────────────────────────────────────────────────────┘ │   │
│  │                                                              │   │
│  │  ┌────────────────────────────────────────────────────────┐ │   │
│  │  │ Other (UI, buffers, overhead)          (~200-500 MB)   │ │   │
│  │  └────────────────────────────────────────────────────────┘ │   │
│  └──────────────────────────────────────────────────────────────┘   │
│                                                                       │
│  Total: ~2-4 GB (depends on game and settings)                       │
└─────────────────────────────────────────────────────────────────────┘

Memory Management Strategies:
┌─────────────────────────────────────────────────────────────────────┐
│ 1. Shader Cache Eviction (Least Recently Used)                      │
│    - Keep hot shaders in memory, evict cold ones                     │
│                                                                       │
│ 2. Texture Streaming                                                 │
│    - Load high-res textures on demand                                │
│    - Downscale if memory pressure                                    │
│                                                                       │
│ 3. Respond to Memory Warnings                                        │
│    applicationDidReceiveMemoryWarning:                               │
│    - Clear caches                                                    │
│    - Reduce quality settings                                         │
│    - Force garbage collection                                        │
│                                                                       │
│ 4. Memory-Mapped Files                                               │
│    - mmap() shader cache from disk (read-only)                       │
│    - Reduces resident memory footprint                               │
└─────────────────────────────────────────────────────────────────────┘
```

## Threading Model

```
┌─────────────────────────────────────────────────────────────────────┐
│                      RPCS3 Thread Architecture                       │
│                                                                       │
│  Main Thread (iOS UI Thread)                                         │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │ - Qt event loop                                                 │ │
│  │ - UI rendering                                                  │ │
│  │ - User input handling (touch, controller)                       │ │
│  │ Priority: Default (QoS: UserInteractive)                        │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                                                       │
│  PPU Thread (PowerPC Emulation)                                      │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │ - Execute PS3 game's main thread                                │ │
│  │ - JIT compilation (if enabled)                                  │ │
│  │ - Syscall handling                                              │ │
│  │ Priority: High (QoS: UserInitiated)                             │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                                                       │
│  SPU Threads (x6) (Cell SPE Emulation)                               │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │ - Execute SPU programs (parallel tasks)                         │ │
│  │ - Heavy SIMD workload (NEON on iOS)                             │ │
│  │ - JIT compilation per SPU (if enabled)                          │ │
│  │ Priority: High (QoS: UserInitiated)                             │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                                                       │
│  RSX Thread (Graphics Emulation)                                     │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │ - Process RSX command buffer from PS3 game                      │ │
│  │ - Translate to Vulkan calls → MoltenVK → Metal                  │ │
│  │ - Texture uploads, shader compilation                           │ │
│  │ Priority: High (QoS: UserInitiated)                             │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                                                       │
│  Audio Thread                                                        │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │ - Mix audio streams from game                                   │ │
│  │ - Feed ring buffer for CoreAudio callback                       │ │
│  │ Priority: Real-time (QoS: UserInteractive, elevated priority)   │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                                                       │
│  RPCN Thread (Network)                                               │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │ - Handle network I/O for online features                        │ │
│  │ - Async socket operations                                       │ │
│  │ Priority: Default (QoS: Utility)                                │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                                                       │
│  Background I/O Threads                                              │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │ - File loading (game data, saves)                               │ │
│  │ - Shader cache loading/saving                                   │ │
│  │ Priority: Low (QoS: Background)                                 │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                                                       │
│  Metal Render Thread (GPU)                                           │
│  ┌────────────────────────────────────────────────────────────────┐ │
│  │ - Submit Metal command buffers to GPU                           │ │
│  │ - Wait for GPU completion                                       │ │
│  │ - Present to screen                                             │ │
│  │ Priority: High (QoS: UserInitiated)                             │ │
│  └────────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────┘

Thread Synchronization:
┌─────────────────────────────────────────────────────────────────────┐
│ - PPU ↔ SPU: Atomic mailbox, signal notification                    │
│ - PPU → RSX: Command buffer (lock-free ring buffer)                 │
│ - RSX → GPU: Vulkan semaphores (mapped to Metal fences)             │
│ - Audio → CoreAudio: Lock-free ring buffer (SPSC queue)             │
│ - UI → Emulation: Qt signal/slot (queued connections)               │
└─────────────────────────────────────────────────────────────────────┘
```

## Platform Abstraction

### Platform-Specific Code Organization

```
rpcs3/
├── Emu/                        # Core emulation (platform-agnostic)
│   ├── Cell/                   # PPU/SPU emulation
│   ├── RSX/                    # Graphics (Vulkan API)
│   ├── Audio/                  # Audio (abstract backend)
│   └── Io/                     # Input (abstract handlers)
│
├── rpcs3qt/                    # Qt UI (mostly cross-platform)
│   ├── main.cpp
│   ├── game_list_frame.cpp
│   └── settings_dialog.cpp
│
├── Utilities/                  # Platform utilities
│   ├── File.cpp                # Filesystem abstraction
│   ├── Thread.cpp              # Threading primitives
│   └── JITLLVM.cpp             # JIT support (platform-specific)
│
└── darwin/                     # Apple-specific (macOS & iOS)
    └── util/
        └── sysinfo_darwin.mm   # iOS/macOS system info

Platform-Specific Implementations:
┌─────────────────────────────────────────────────────────────────────┐
│ #ifdef __APPLE__                                                     │
│   #include <TargetConditionals.h>                                    │
│   #if TARGET_OS_IPHONE                                               │
│     // iOS-specific code                                             │
│   #elif TARGET_OS_MAC                                                │
│     // macOS-specific code                                           │
│   #endif                                                             │
│ #elif defined(_WIN32)                                                │
│   // Windows-specific code                                           │
│ #elif defined(__linux__)                                             │
│   // Linux-specific code                                             │
│ #endif                                                               │
└─────────────────────────────────────────────────────────────────────┘

iOS-Specific Adaptations:
┌─────────────────────────────────────────────────────────────────────┐
│ File System:                                                         │
│   - Use NSSearchPathForDirectoriesInDomains() for documents path     │
│   - UIDocumentPickerViewController for file selection                │
│   - Bookmark NSURL for persistent file access                        │
│                                                                       │
│ JIT:                                                                 │
│   - Runtime check for JIT availability                               │
│   - Fall back to interpreter if JIT unavailable                      │
│   - MAP_JIT flag for mmap() on jailbroken devices                    │
│                                                                       │
│ Graphics:                                                            │
│   - CAMetalLayer instead of native Vulkan                            │
│   - MoltenVK translation layer (transparent to RPCS3)                │
│                                                                       │
│ Input:                                                               │
│   - GCController API for MFi/Bluetooth controllers                   │
│   - UITouch events for virtual gamepad                               │
│   - HIDManager for HID devices (DS4/DualSense)                       │
│                                                                       │
│ Audio:                                                               │
│   - AVAudioSession for audio routing & categories                    │
│   - Audio Unit callback for low-latency output                       │
│                                                                       │
│ Memory:                                                              │
│   - Monitor UIApplicationDidReceiveMemoryWarningNotification         │
│   - Aggressive cache eviction                                        │
│   - Texture quality reduction under pressure                         │
└─────────────────────────────────────────────────────────────────────┘
```

## Build System Integration

```
CMakeLists.txt (Root)
├── if(APPLE)
│   ├── if(IOS)
│   │   ├── Set iOS-specific compiler flags
│   │   ├── Link iOS frameworks (UIKit, Metal, CoreAudio, GameController)
│   │   ├── Add Info.plist configuration
│   │   ├── Set code signing identity
│   │   └── Configure MoltenVK for iOS
│   │   
│   └── else() # macOS
│       └── Configure for macOS
│
└── add_subdirectory(rpcs3)

Key iOS CMake Configuration:
┌─────────────────────────────────────────────────────────────────────┐
│ set(CMAKE_SYSTEM_NAME iOS)                                           │
│ set(CMAKE_OSX_DEPLOYMENT_TARGET 15.0)                                │
│ set(CMAKE_OSX_ARCHITECTURES arm64)                                   │
│                                                                       │
│ # Frameworks                                                         │
│ find_library(UIKIT UIKit REQUIRED)                                   │
│ find_library(METAL Metal REQUIRED)                                   │
│ find_library(GAMECONTROLLER GameController REQUIRED)                 │
│                                                                       │
│ target_link_libraries(rpcs3                                          │
│     ${UIKIT}                                                         │
│     ${METAL}                                                         │
│     ${GAMECONTROLLER}                                                │
│     MoltenVK                                                         │
│     Qt6::Core Qt6::Gui Qt6::Widgets                                  │
│ )                                                                    │
│                                                                       │
│ # Disable unsupported features on iOS                                │
│ set(USE_LIBEVDEV OFF)     # Linux-only                               │
│ set(USE_DISCORD_RPC OFF)  # Not available on iOS                     │
└─────────────────────────────────────────────────────────────────────┘
```

## Conclusion

This architectural overview provides a comprehensive understanding of how RPCS3 integrates with iOS:

1. **Metal Backend**: Vulkan API calls are transparently translated to Metal via MoltenVK
2. **Input System**: Multiple input sources (touch, MFi, Bluetooth) unified into PS3 controller state
3. **Audio System**: CoreAudio provides low-latency audio output with careful buffer management
4. **UI Shell**: Qt framework adapted for iOS with touch-friendly enhancements
5. **Memory Management**: Careful resource management to stay within iOS limits
6. **Threading**: Dedicated threads for CPU, GPU, audio with proper priorities
7. **Platform Abstraction**: Clean separation of platform-specific code

For more details on specific components, refer to the source code and related documentation.
