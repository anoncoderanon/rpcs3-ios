# RPCS3 Release Checklist

This document outlines the comprehensive checklist for releasing RPCS3 builds, including App Store / TestFlight distribution requirements.

## Pre-Release Preparation

### Version & Branding
- [ ] Update version numbers in `rpcs3/rpcs3_version.cpp`
- [ ] Update CHANGELOG or release notes
- [ ] Verify Info.plist keys (CFBundleShortVersionString, CFBundleVersion, etc.)
- [ ] Ensure copyright year is current in About dialog and license files

### Testing
- [ ] Run full unit test suite (`BUILD_RPCS3_TESTS=ON`)
- [ ] Test on all supported platforms (Windows, Linux, macOS Intel, macOS Apple Silicon, FreeBSD)
- [ ] Smoke test: Launch application, load at least one game, verify renderer selection
- [ ] Test key emulation subsystems:
  - PPU/SPU interpreters and recompilers
  - RSX graphics (Vulkan, OpenGL)
  - Audio backends (Cubeb, FAudio)
  - Input via SDL/HID
  - Save data, trophy, patch management
- [ ] Validate network features (RPCN, firmware updates)

### Legal & Compliance
- [ ] Review and update third-party license attributions (see [LICENSE-THIRD-PARTY.md](LICENSE-THIRD-PARTY.md))
- [ ] Verify GPL v2 compliance: source availability, no proprietary dependencies
- [ ] Check for new dependencies introduced since last release
- [ ] Update privacy manifest if data collection or APIs have changed

## macOS / TestFlight Specific

### Code Signing & Entitlements
- [ ] Verify entitlements file (`darwin/RPCS3.entitlements`) includes:
  - `com.apple.security.cs.allow-jit` (required for dynamic recompilation)
  - `com.apple.developer.kernel.extended-virtual-addressing` (for large memory allocations)
  - `com.apple.security.cs.allow-unsigned-executable-memory` (for JIT)
  - `com.apple.security.cs.disable-library-validation` (for bundled dylibs)
- [ ] Provision profile configured with appropriate App ID and entitlements (store secret as `MACOS_PROVISION_PROFILE_BASE64`)
- [ ] Developer certificate (Distribution or Mac App Distribution) available (store secret as `MACOS_CERT_P12_BASE64` and `MACOS_CERT_PASSWORD`)
- [ ] Code signing identity set correctly (e.g., `Developer ID Application: <Your Name>`)
- [ ] Hardened runtime enabled (`--options=runtime`)

### Privacy Manifest (`darwin/PrivacyInfo.xcprivacy`)
- [ ] Declared use of required reason APIs:
  - File timestamp access (e.g., game save metadata)
  - System boot time (for timing/performance measurements)
  - Disk space checks (for user-facing warnings)
  - User defaults (for application preferences)
- [ ] Set `NSPrivacyTracking` to `false` (RPCS3 does not track users)
- [ ] Leave `NSPrivacyCollectedDataTypes` empty (no telemetry or data collection)

### App Store Connect Submission
- [ ] Build and sign IPA via `.github/workflows/apple-testflight.yml` or manually with `darwin/package-testflight.sh`
- [ ] Extract dSYM archive and keep it for later symbol upload
- [ ] Upload IPA using:
  - Xcode Transporter (GUI)
  - `xcrun altool --upload-app` (CLI)
  - Fastlane or other CI/CD automation
- [ ] Upload dSYM archive to App Store Connect > Activity > Build > dSYMs
- [ ] Fill out export compliance form (RPCS3 uses encryption but is open-source)
- [ ] Set release notes / "What's New" text
- [ ] Choose distribution: Internal Testing or External Testing (TestFlight)
- [ ] For full App Store release, complete App Review information (demo account, review notes)

### CI/CD Configuration (GitHub Actions)
- [ ] Secrets configured:
  - `MACOS_CERT_P12_BASE64`: Base64-encoded .p12 certificate
  - `MACOS_CERT_PASSWORD`: Password for .p12 certificate
  - `MACOS_PROVISION_PROFILE_BASE64`: Base64-encoded provisioning profile
  - `MACOS_SIGN_IDENTITY`: e.g., "Developer ID Application: ..."
- [ ] Workflow runs on push to `release/**` branches or via manual dispatch
- [ ] Artifacts uploaded include:
  - IPA bundle for TestFlight
  - dSYM archive for crash symbolication
  - Release 7z archives (traditional distribution)

## Windows Release

- [ ] Verify MSVC build succeeds with Release configuration
- [ ] Include all runtime dependencies (Qt DLLs, Vulkan loader, LLVM libs, etc.)
- [ ] Code sign .exe with Authenticode (if available)
- [ ] Package as .7z and/or installer

## Linux Release

- [ ] Build AppImage with all necessary libraries bundled
- [ ] Test on major distros: Ubuntu, Fedora, Arch
- [ ] Ensure no absolute paths or hardcoded system library references

## Post-Release

- [ ] Tag release in Git: `git tag -a v<version> -m "Release <version>"`
- [ ] Push tag: `git push origin v<version>`
- [ ] Upload release artifacts to GitHub Releases (if using .ci/github-upload.sh)
- [ ] Update website / download page (https://rpcs3.net)
- [ ] Announce on Discord, Twitter, Reddit, etc.
- [ ] Monitor crash reports and user feedback
- [ ] Update documentation wiki if new features are included

## Troubleshooting

### macOS Signing Issues
- **"code object is not signed at all"**: Re-run codesign with `--force` flag
- **"invalid signature"**: Ensure entitlements match provisioning profile capabilities
- **"errSecInternalComponent"**: Keychain may be locked; run `security unlock-keychain`

### TestFlight Upload Failures
- **"Invalid Signature"**: Verify the app was signed with a Distribution certificate, not Developer ID
- **"Missing entitlements"**: Check that provisioning profile includes JIT and extended VM entitlements
- **"Invalid Bundle"**: Ensure Info.plist CFBundleVersion is an integer or build number format

### Symbols Not Loading
- Confirm dSYM UUID matches the binary: `dwarfdump --uuid <binary>`
- Upload dSYM via App Store Connect UI or `xcrun symbols` CLI tool

## References

- [Apple Code Signing Guide](https://developer.apple.com/documentation/xcode/code-signing)
- [Hardened Runtime Documentation](https://developer.apple.com/documentation/security/hardened_runtime)
- [TestFlight Documentation](https://developer.apple.com/testflight/)
- [Required Reason API](https://developer.apple.com/documentation/bundleresources/privacy_manifest_files/describing_use_of_required_reason_api)
- [RPCS3 Building Guide](../BUILDING.md)
