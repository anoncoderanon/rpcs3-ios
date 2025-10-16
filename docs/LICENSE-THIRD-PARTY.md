# Third-Party License Attributions

RPCS3 bundles and/or links against the following third-party components. This list is curated alongside the sources contained under the `3rdparty/` directory and the platform-specific package scripts. Refer to the upstream projects for full license texts and, when required, copy the license files into your distribution packages.

| Component | License | Source / Notes |
|-----------|---------|----------------|
| Qt 6 (QtBase, QtMultimedia, QtSvg) | GNU LGPLv3 (with commercial option) | https://www.qt.io/licensing |
| LLVM | Apache License v2.0 with LLVM Exceptions | https://llvm.org | 
| MoltenVK | Apache License v2.0 | https://github.com/KhronosGroup/MoltenVK |
| Vulkan Loader, Headers, Tools | Apache License v2.0 | https://github.com/KhronosGroup/Vulkan-Loader |
| FFmpeg | LGPLv2.1 / GPLv2 (configuration dependent) | https://ffmpeg.org |
| FAudio | zlib License | https://github.com/FNA-XNA/FAudio |
| Cubeb | ISC License | https://github.com/mozilla/cubeb |
| SDL3 | zlib License | https://github.com/libsdl-org/SDL |
| OpenAL Soft | LGPLv2 | https://github.com/kcat/openal-soft |
| asmjit | zlib License | https://github.com/asmjit/asmjit |
| glslang | Apache License v2.0 | https://github.com/KhronosGroup/glslang |
| pugixml | MIT License | https://github.com/zeux/pugixml |
| yaml-cpp | MIT License | https://github.com/jbeder/yaml-cpp |
| wolfSSL | GPLv3 / commercial | https://www.wolfssl.com |
| zlib | zlib License | https://zlib.net |
| zstd | BSD 3-Clause | https://github.com/facebook/zstd |
| OpenCV | BSD 3-Clause | https://opencv.org |
| miniupnpc | BSD 3-Clause | https://miniupnp.tuxfamily.org |
| RtMidi | MIT License | https://github.com/thestk/rtmidi |
| 7-Zip | GNU LGPLv2.1 + unRAR restrictions | https://www.7-zip.org |
| Discord RPC | MIT License | https://github.com/discord/discord-rpc |
| SoundTouch | LGPLv2.1 | https://gitlab.com/soundtouch/soundtouch |
| Pine | MIT License | https://github.com/Overfl0/pine |
| BCDEC | MIT License | https://github.com/knarkowicz/BCCDecoder |

## Attribution Guidance

1. **Distribute License Texts**: When shipping binaries, include the original license text for each component in `LICENSES/` or an equivalent directory. Many projects already include the license file adjacent to their source in `3rdparty/`.
2. **Dynamic vs. Static Linking**: Some libraries (e.g., FFmpeg, Qt) may impose stronger obligations when statically linked. RPCS3 ships these dynamically to remain compatible with LGPL requirements.
3. **GPL Compatibility**: RPCS3 is licensed under GPLv2. Ensure any new dependency is GPL-compatible before inclusion.
4. **Additional Notices**: If a component requires an attribution notice (e.g., Qt), include that text in About dialogs or documentation.
5. **Translations & Assets**: Credit volunteer translation teams and icon/font authors when distributing localized builds.

For a comprehensive view of license headers and redistribution obligations, refer to each project's official documentation and the files under `3rdparty/<component>/`.
