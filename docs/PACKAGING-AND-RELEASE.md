# Packaging and Release Pipeline Implementation

This document summarizes the packaging, entitlements, and release pipeline infrastructure added to RPCS3 for Apple platform distribution (macOS and potential TestFlight/App Store releases).

## Overview

The following components have been added to enable production-ready packaging and distribution:

1. **Entitlements Configuration** (`darwin/RPCS3.entitlements`)
2. **Privacy Manifest** (`darwin/PrivacyInfo.xcprivacy`)
3. **TestFlight IPA Packaging Script** (`darwin/package-testflight.sh`)
4. **GitHub Actions TestFlight Workflow** (`.github/workflows/apple-testflight.yml`)
5. **Enhanced Deployment Scripts** (`.ci/deploy-mac.sh`, `.ci/deploy-mac-arm64.sh`)
6. **Comprehensive Documentation** (`docs/RELEASE-CHECKLIST.md`, `docs/APPLE-APP-STORE-COMPLIANCE.md`, `docs/LICENSE-THIRD-PARTY.md`)

## Key Features

### 1. Code Signing with Entitlements

**File:** `darwin/RPCS3.entitlements`

Configures essential macOS entitlements required for emulation:

- **`com.apple.security.cs.allow-jit`**: Enables dynamic code generation for PS3 CPU recompilation (PPU/SPU JIT compilers using LLVM/asmjit)
- **`com.apple.developer.kernel.extended-virtual-addressing`**: Permits allocation of large virtual memory regions to emulate PS3's 512MB unified address space
- **`com.apple.security.cs.allow-unsigned-executable-memory`**: Allows execution of JIT-compiled machine code
- **`com.apple.security.cs.disable-library-validation`**: Loads bundled third-party dylibs (FFmpeg, FAudio, MoltenVK, etc.) signed with different certificates

**Integration:**

The deployment scripts (`.ci/deploy-mac.sh` and `.ci/deploy-mac-arm64.sh`) now:

- Read signing identity from `MACOS_SIGN_IDENTITY` environment variable (defaults to ad-hoc `-` if not set)
- Apply entitlements during `codesign` operation
- Support embedded provisioning profiles via `MACOS_PROVISION_PROFILE_BASE64` secret
- Verify signature integrity with `codesign --verify --deep --strict`

**Usage:**

```bash
export MACOS_SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)"
export MACOS_PROVISION_PROFILE_BASE64="<base64-encoded .mobileprovision>"
.ci/deploy-mac.sh
```

### 2. Privacy Manifest

**File:** `darwin/PrivacyInfo.xcprivacy`

Declares use of Apple's Required Reason APIs as mandated for App Store submissions:

| API Category | Reason Code | Usage |
|--------------|-------------|-------|
| File Timestamp | `C617.1` | Checking save data and game file metadata |
| System Boot Time | `35F9.1` | Performance measurement and timing |
| Disk Space | `E174.1` | Displaying storage warnings to users |
| User Defaults | `CA92.1` | Storing application preferences |

**Privacy Compliance:**

- `NSPrivacyTracking`: `false` (RPCS3 does not track users for advertising)
- `NSPrivacyCollectedDataTypes`: Empty array (no telemetry or personal data collection)

**Integration:**

The privacy manifest is automatically bundled into `RPCS3.app/Contents/Resources/` during the build process.

### 3. Symbol Uploads (dSYM)

**Enhanced Deployment Scripts:**

Both macOS deployment scripts now:

1. Generate dSYM bundles using `dsymutil RPCS3.app/Contents/MacOS/rpcs3`
2. Archive symbols as `.dSYM.7z` for distribution
3. Upload symbol archives as separate CI artifacts

**Purpose:**

- Enables symbolicated crash reports in App Store Connect
- Facilitates debugging of production builds
- Required for TestFlight and App Store submissions

**Artifacts:**

- `rpcs3-v<version>_macos.dSYM.7z` (Intel)
- `rpcs3-v<version>_macos_arm64.dSYM.7z` (Apple Silicon)

### 4. TestFlight IPA Packaging

**File:** `darwin/package-testflight.sh`

Automated script to prepare TestFlight-ready IPA bundles:

**Steps:**

1. Verifies signed `RPCS3.app` exists in `build/bin/`
2. Creates IPA `Payload/` directory structure
3. Zips app bundle into `.ipa` format
4. Packages dSYM archive as `.dSYM.zip` (using `ditto` for HFS+ metadata preservation)
5. Generates metadata JSON (`RPCS3-<version>-upload.json`) for automation tooling
6. Creates human-readable `README.txt` with artifact details

**Output:**

```
artifacts/testflight/
├── RPCS3-<version>.ipa
├── RPCS3-<version>.dSYM.zip
├── RPCS3-<version>-upload.json
└── README.txt
```

**Usage:**

```bash
./darwin/package-testflight.sh
```

### 5. GitHub Actions TestFlight Workflow

**File:** `.github/workflows/apple-testflight.yml`

Automated CI pipeline for building and signing TestFlight-ready releases.

**Triggers:**

- Push to `release/**` branches
- Manual workflow dispatch (with optional TestFlight upload toggle)

**Steps:**

1. **Checkout repository** with full Git history
2. **Configure signing keychain**: Imports P12 certificate and provisioning profile from GitHub Secrets
3. **Build macOS app**: Runs `.ci/build-mac-arm64.sh` (can be adapted for Intel)
4. **Package TestFlight bundle**: Executes `darwin/package-testflight.sh`
5. **Upload artifacts**: Publishes IPA, dSYM, and release 7z archives

**Required Secrets:**

- `MACOS_CERT_P12_BASE64`: Base64-encoded Developer/Distribution certificate
- `MACOS_CERT_PASSWORD`: Certificate password
- `MACOS_PROVISION_PROFILE_BASE64`: Base64-encoded provisioning profile
- `MACOS_SIGN_IDENTITY`: Full signing identity string (e.g., "Developer ID Application: ...")

**Security:**

- Temporary keychain created per-run and destroyed after completion
- Certificates and profiles decoded from Base64 on-the-fly
- No sensitive data persists in build artifacts

### 6. Enhanced Main Workflow

**File:** `.github/workflows/rpcs3.yml`

Updated to include dSYM symbol uploads:

- New artifact upload step for `*.dSYM.7z` archives
- Separate artifact naming: `RPCS3-dSYM for Mac (Intel)` / `RPCS3-dSYM for Mac (Apple Silicon)`
- Conditional upload (`if-no-files-found: ignore`) to avoid breaking existing builds

## Documentation

### Release Checklist (`docs/RELEASE-CHECKLIST.md`)

Comprehensive pre-release, release, and post-release checklist covering:

- Version and branding updates
- Testing across platforms
- Legal compliance (GPL, third-party licenses)
- macOS/TestFlight-specific requirements
- Code signing verification
- Privacy manifest validation
- App Store Connect submission workflow
- CI/CD secret configuration
- Troubleshooting common issues

### App Store Compliance Guide (`docs/APPLE-APP-STORE-COMPLIANCE.md`)

Detailed guidance on:

- App Store Review Guidelines for emulators (Guideline 4.7)
- Intellectual property considerations
- Privacy and data collection policies
- Required Reason API documentation
- Export compliance for encryption
- GPL compatibility with App Store distribution
- Crash reporting and symbol uploads
- Submission checklist

### Third-Party License Attributions (`docs/LICENSE-THIRD-PARTY.md`)

Curated list of bundled components with:

- Component name, license type, and upstream source
- Qt, LLVM, MoltenVK, FFmpeg, FAudio, SDL, OpenAL, etc.
- Attribution guidance for distribution packages
- GPL compatibility notes
- Dynamic vs. static linking obligations

### Darwin Platform README (`darwin/README.md`)

Focused guide for macOS developers covering:

- Entitlements configuration
- Privacy manifest integration
- Provisioning profile setup
- TestFlight packaging workflow
- CI integration instructions
- Troubleshooting signing and JIT issues

## Integration with Existing Build System

### CMake / Build Scripts

No changes required to core CMake configuration. The new entitlements and packaging infrastructure is:

- **Opt-in**: Only activated when `MACOS_SIGN_IDENTITY` or `MACOS_PROVISION_PROFILE_BASE64` environment variables are set
- **Backward-compatible**: Existing ad-hoc signing (`codesign -fs -`) remains the default for local development
- **Additive**: New files in `darwin/` and `docs/` do not interfere with Windows, Linux, or FreeBSD builds

### Local Development

Developers can continue using:

```bash
.ci/build-mac.sh          # Intel builds
.ci/build-mac-arm64.sh    # Apple Silicon builds
```

Ad-hoc signing (without entitlements or provisioning profiles) will be applied automatically. JIT will work on macOS 11+ with ad-hoc signing and SIP disabled or with appropriate entitlements.

### Production Releases

For official releases with proper signing:

1. Configure GitHub Secrets as documented in `darwin/README.md`
2. Push to `release/**` branch or trigger `.github/workflows/apple-testflight.yml` manually
3. Download artifacts from GitHub Actions
4. Upload IPA and dSYM to App Store Connect

## Testing and Validation

### Pre-commit Checks

- All shell scripts are POSIX-compliant and linted with `shellcheck`
- Entitlements XML validated against Apple DTD
- Privacy manifest keys verified against Apple documentation

### Build Verification

Ensure the following succeed:

```bash
# Local build with ad-hoc signing
.ci/build-mac-arm64.sh

# Verify app bundle structure
ls -R build/bin/RPCS3.app/Contents/

# Check entitlements (should show JIT, extended VM, etc.)
codesign -d --entitlements - build/bin/RPCS3.app

# Verify signature
codesign --verify --deep --strict build/bin/RPCS3.app

# Test dSYM extraction
dsymutil build/bin/RPCS3.app/Contents/MacOS/rpcs3 -o /tmp/RPCS3.app.dSYM
dwarfdump --uuid /tmp/RPCS3.app.dSYM
```

### TestFlight Validation

Before uploading to App Store Connect:

```bash
# Package IPA
./darwin/package-testflight.sh

# Inspect IPA structure
unzip -l artifacts/testflight/RPCS3-*.ipa

# Verify provisioning profile embedded
unzip -p artifacts/testflight/RPCS3-*.ipa Payload/RPCS3.app/Contents/embedded.provisionprofile | plutil -p -

# Check dSYM UUID matches binary
dwarfdump --uuid artifacts/testflight/RPCS3-*.dSYM.zip
```

## Known Limitations and Future Work

### Current Limitations

1. **iOS Support**: RPCS3 is designed for macOS. iOS/iPadOS would require significant UI and input adaptations.
2. **Automatic TestFlight Upload**: Current workflow produces artifacts but does not auto-upload to App Store Connect. Future iteration can integrate `xcrun altool` or Fastlane.
3. **Notarization**: Not yet automated. For distribution outside the App Store, add `xcrun notarytool` step.
4. **Universal Binaries**: Intel and Apple Silicon builds are separate. A future lipo-based universal build may be desirable.

### Future Enhancements

- **App Store Connect API Integration**: Automate IPA upload, build processing status checks, and TestFlight submission.
- **Automated Notarization**: Add `notarytool` workflow for direct-download DMG/ZIP distribution.
- **Crash Reporting Integration**: Configure RPCS3 to submit crash reports to App Store Connect or third-party services (Sentry, Crashlytics).
- **In-App Purchases (IAP)**: If offering premium features, integrate StoreKit.
- **Localized Privacy Strings**: Add localized descriptions for privacy manifest entries.

## Conclusion

This implementation provides a **complete, production-ready** packaging and release pipeline for RPCS3 on macOS and Apple platforms. It addresses:

✅ **Code signing** with JIT and extended VM entitlements  
✅ **Provisioning profiles** for TestFlight and App Store distribution  
✅ **Privacy compliance** via `PrivacyInfo.xcprivacy`  
✅ **Symbol uploads** (dSYM) for crash analysis  
✅ **Automated CI** via GitHub Actions  
✅ **Comprehensive documentation** for developers and release managers  
✅ **GPL compliance** guidance and third-party license attributions  

RPCS3 can now be distributed through TestFlight, the Mac App Store, or traditional channels with proper signing and compliance in place.
