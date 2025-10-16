# Apple App Store Compliance Guide for RPCS3

This document outlines considerations and recommendations for distributing RPCS3 through Apple's App Store (macOS) or TestFlight, focusing on legal, technical, and policy compliance.

---

## Overview

RPCS3 is an emulator designed to run PlayStation 3 software. Apple's App Store policies **permit emulators** under certain conditions (as of recent policy updates), but they impose strict requirements around content, code signing, privacy, and user protection. This document consolidates these requirements.

---

## App Store Review Guidelines

### Emulator-Specific Policies

Apple now allows emulators on iOS and macOS under **Guideline 4.7** (as updated in recent policies). Key requirements:

- **No Pre-bundled ROMs**: The app must not ship with copyrighted game binaries, firmware, or BIOS files. Users must supply their own legally obtained PS3 content.
- **User-Provided Content**: All game files must be provided by the user via File Picker or similar mechanisms. Avoid embedding pirated content or linking to unauthorized ROM sites.
- **In-App Purchases**: If you offer additional content or features (e.g., shaders, overlays, DLC), you must use App Store's IAP system for digital goods. Do not circumvent IAP with external payment methods.
- **Content Ratings**: The app must be rated appropriately (e.g., 17+ for Mature content if users can load M-rated games). Consider implementing parental controls or content warnings.

### Legal and Compliance

- **Intellectual Property**: Make clear in the app description and onboarding that users must own the original PS3 game and legally dump their own firmware/BIOS.
- **Reverse Engineering & Trademarks**: RPCS3 is independently developed and does not use Sony's proprietary code. The app does not infringe on Sony's trademarks (PlayStation, PS3) when used for compatibility descriptions, but avoid suggesting official endorsement.
- **License Compliance**: RPCS3 is GPLv2. Ensure all App Store distributions comply with GPL obligations (source availability, no DRM that restricts modification). Apple's FairPlay DRM may conflict with GPLv2; consider distributing via macOS App Store or TestFlight under appropriate licensing exceptions or waivers (consult legal counsel).

---

## Privacy & Data Collection

Apple requires a **Privacy Manifest** (`PrivacyInfo.xcprivacy`) for apps using Required Reason APIs. RPCS3 accesses system APIs for:

- **File Timestamps**: Checking save data modification times → Reason code `C617.1`
- **System Boot Time**: Performance measurement and uptime checks → Reason code `35F9.1`
- **Disk Space**: Displaying free space warnings → Reason code `E174.1`
- **User Defaults**: Storing app preferences locally → Reason code `CA92.1`

Ensure the included privacy manifest accurately reflects these APIs. **Do not collect personal data or telemetry without user consent.**

### Tracking & Analytics

RPCS3 does **not** perform tracking for advertising. Set `NSPrivacyTracking` to `false`. If you later integrate analytics (e.g., crash reporting via third-party SDK), update the privacy manifest and display a consent dialog if required by GDPR or CCPA.

---

## Code Signing & Entitlements

### Required Entitlements

Located in `darwin/RPCS3.entitlements`:

1. **`com.apple.security.cs.allow-jit`**  
   Essential for dynamic recompilation of PS3 CPU (PPU/SPU) code. Without this, emulation will fail.

2. **`com.apple.developer.kernel.extended-virtual-addressing`**  
   Allows allocation of large virtual memory regions for PS3's 256MB XDR and 256MB GDDR3 memory model.

3. **`com.apple.security.cs.allow-unsigned-executable-memory`**  
   Permits JIT-compiled code to execute. Required for LLVM-based recompilers.

4. **`com.apple.security.cs.disable-library-validation`**  
   Allows loading of bundled third-party dylibs (FFmpeg, FAudio, etc.) not signed with the same Team ID.

### Hardened Runtime

- Use `--options=runtime` when code signing.
- Avoid deprecated flags like `--deep`; sign each nested binary (frameworks, plugins) individually.
- Test notarization (required for distribution outside Mac App Store) via `xcrun notarytool`.

### Provisioning Profiles

For TestFlight and App Store distribution, obtain a provisioning profile from Apple Developer portal that includes:

- The App ID (e.g., `com.rpcs3.emulator`)
- The JIT and extended VM entitlements (must be enabled in Certificates, Identifiers & Profiles)
- The Developer Certificate

Store the profile as a Base64 secret (`MACOS_PROVISION_PROFILE_BASE64`) for CI automation.

---

## App Store Content & Metadata

### App Name & Bundle Identifier

- **Display Name**: "RPCS3" or "RPCS3 Emulator"
- **Bundle Identifier**: `com.rpcs3.emulator` (or similar, unique to your team)
- **Category**: Entertainment or Utilities
- **Age Rating**: 17+ (to cover potential Mature game content)

### Description & Keywords

- Clearly state that the app is an emulator and requires user-provided PS3 software.
- Avoid implying official Sony affiliation or endorsement.
- Highlight features: high compatibility, Vulkan/Metal rendering, save state management, etc.
- Keywords: "emulator", "PS3", "PlayStation", "retro gaming", "compatibility"

### Screenshots

- Show the app UI (game library, settings) but **do not** include copyrighted game assets unless you have explicit permission or use homebrew/open-source games.
- Consider using a test homebrew app or blurred/generic placeholder images.

### App Review Notes

Provide a step-by-step guide for reviewers:

1. Launch RPCS3.
2. Install a PS3 firmware file (link to Sony's official updates or a test homebrew).
3. Load a homebrew `.pkg` or provide a test game that is legally redistributable.
4. Demonstrate rendering and basic functionality.

Do **not** expect reviewers to dump their own games; supply a test package.

---

## Export Compliance

RPCS3 uses encryption (e.g., TLS for RPCN, cryptographic libraries for PS3 decryption). When submitting to App Store Connect:

- Declare that the app uses encryption.
- Indicate that the app is **open-source** and not subject to EAR 5 Part 740.13(e) (mass-market encryption exemption).
- Provide a link to the GitHub repository if requested.

---

## Crash Reporting & Symbol Upload

To diagnose crashes in production:

1. **Generate dSYM**: Use `dsymutil` during the build process (already automated in `.ci/deploy-mac.sh`).
2. **Upload to App Store Connect**: After IPA submission, upload the dSYM archive via App Store Connect → Activity → Build → Upload dSYMs.
3. **Verify UUID Match**: Ensure the dSYM UUID matches the binary:
   ```bash
   dwarfdump --uuid RPCS3.app/Contents/MacOS/rpcs3
   ```

Symbolicated crash logs will appear in App Store Connect → Crashes.

---

## GPL Compliance with App Store

### Known Issues

Apple's FairPlay DRM and Terms of Service have historically been considered incompatible with GPLv2 (FSF position). However:

- **macOS App Store** allows apps without FairPlay DRM.
- **TestFlight** does not impose permanent DRM on macOS apps.
- Some GPL projects (e.g., VLC) have navigated this via LGPL or copyright holder permission.

### Recommendations

1. **Seek Legal Counsel**: If distributing a GPLv2 app via App Store, consult with a lawyer specializing in open-source licensing.
2. **Alternative Distribution**: Consider distributing RPCS3 via:
   - Direct download from rpcs3.net (preferred)
   - Homebrew package manager
   - GitHub Releases
3. **Dual Licensing**: If the RPCS3 team has full copyright ownership, consider offering a proprietary App Store license alongside GPL.

---

## Checklist for App Store Submission

- [ ] Entitlements file (`darwin/RPCS3.entitlements`) configured with JIT, extended VM
- [ ] Privacy manifest (`darwin/PrivacyInfo.xcprivacy`) includes all Required Reason APIs
- [ ] No bundled copyrighted ROMs, BIOS, or firmware
- [ ] App description clarifies users must provide their own content
- [ ] Code signed with Distribution certificate and valid provisioning profile
- [ ] Hardened runtime enabled
- [ ] dSYM uploaded for crash symbolication
- [ ] Export compliance declared
- [ ] Test account or homebrew app provided for App Review
- [ ] Third-party license attributions included (About dialog, `docs/LICENSE-THIRD-PARTY.md`)
- [ ] GPL compliance strategy documented (if applicable)

---

## References

- [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Guideline 4.7 (Emulators)](https://developer.apple.com/app-store/review/guidelines/#third-party-software)
- [Privacy Manifest Files](https://developer.apple.com/documentation/bundleresources/privacy_manifest_files)
- [Hardened Runtime](https://developer.apple.com/documentation/security/hardened_runtime)
- [Code Signing Guide](https://developer.apple.com/documentation/xcode/code-signing)
- [FSF on App Store & GPL](https://www.fsf.org/blogs/licensing/more-about-the-app-store-gpl-enforcement)
- [RPCS3 Project Homepage](https://rpcs3.net)
