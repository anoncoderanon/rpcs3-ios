# macOS / Apple Platform Resources

This directory contains platform-specific configuration files and tooling for packaging and distributing RPCS3 on macOS and potentially iOS (via TestFlight).

## Contents

### `RPCS3.entitlements`
Entitlements file required for code signing RPCS3 with JIT and extended virtual memory support.

**Key Entitlements:**
- `com.apple.security.cs.allow-jit` – Enables dynamic code generation for PS3 CPU recompilation
- `com.apple.developer.kernel.extended-virtual-addressing` – Allows large virtual memory allocations
- `com.apple.security.cs.allow-unsigned-executable-memory` – Permits JIT code execution
- `com.apple.security.cs.disable-library-validation` – Loads bundled third-party dylibs

**Usage:**
```bash
codesign --entitlements darwin/RPCS3.entitlements --sign "Developer ID" RPCS3.app
```

Referenced automatically by `.ci/deploy-mac.sh` and `.ci/deploy-mac-arm64.sh`.

---

### `PrivacyInfo.xcprivacy`
Privacy manifest documenting RPCS3's use of Apple's Required Reason APIs.

**Declared APIs:**
- File timestamp access (save data metadata)
- System boot time (performance measurement)
- Disk space queries (storage warnings)
- User defaults (preferences storage)

Does **not** track users or collect personal data.

**Integration:**
Bundle this file in `RPCS3.app/Contents/Resources/` or embed via Xcode project.

**References:**
- [Privacy Manifest Files](https://developer.apple.com/documentation/bundleresources/privacy_manifest_files)

---

### `package-testflight.sh`
Shell script to package the signed macOS app bundle into an IPA suitable for TestFlight submission.

**Workflow:**
1. Compiles app bundle via CI (`build/bin/RPCS3.app`)
2. Signs with provisioning profile
3. Creates `Payload/` directory structure
4. Zips into `.ipa`
5. Packages dSYM for crash symbolication
6. Outputs metadata JSON for automation

**Usage:**
```bash
export BUILD_ARTIFACTSTAGINGDIRECTORY=./artifacts
./darwin/package-testflight.sh
```

Artifacts produced:
- `RPCS3-<version>.ipa`
- `RPCS3-<version>.dSYM.zip`
- `RPCS3-<version>-upload.json`
- `README.txt` (submission guide)

---

## Provisioning Profiles

To sign for TestFlight or App Store distribution:

1. **Create an App ID** in Apple Developer portal:
   - Identifier: `com.rpcs3.emulator` (or your preference)
   - Capabilities: JIT Compilation (if available), Extended Virtual Addressing

2. **Generate a Provisioning Profile**:
   - Type: Mac App Store or Developer ID (for notarization)
   - Include your Distribution certificate
   - Download and Base64-encode for CI:
     ```bash
     base64 -i RPCS3.mobileprovision | pbcopy
     ```
   - Store in GitHub Secrets as `MACOS_PROVISION_PROFILE_BASE64`

3. **Export Signing Certificate**:
   - Export from Keychain as `.p12`
   - Base64-encode:
     ```bash
     base64 -i Cert.p12 | pbcopy
     ```
   - Store as `MACOS_CERT_P12_BASE64`
   - Store password as `MACOS_CERT_PASSWORD`

4. **Set Signing Identity**:
   - Store the full identity string (e.g., `"Mac Developer: Name (TEAMID)"`) as `MACOS_SIGN_IDENTITY`

---

## CI Integration

See `.github/workflows/apple-testflight.yml` for automated builds.

**Secrets Required:**
- `MACOS_CERT_P12_BASE64`
- `MACOS_CERT_PASSWORD`
- `MACOS_PROVISION_PROFILE_BASE64`
- `MACOS_SIGN_IDENTITY`

**Triggering:**
- Push to `release/**` branches
- Manual workflow dispatch

**Artifacts:**
- TestFlight-ready IPA
- dSYM archives
- Traditional 7z releases

---

## Documentation

Comprehensive guides:

- [Release Checklist](../docs/RELEASE-CHECKLIST.md) – Step-by-step release process
- [Third-Party Licenses](../docs/LICENSE-THIRD-PARTY.md) – Bundled dependencies and attributions
- [App Store Compliance](../docs/APPLE-APP-STORE-COMPLIANCE.md) – Legal, privacy, and policy considerations

---

## Troubleshooting

### Signing Errors
- **"errSecInternalComponent"**: Unlock the keychain:
  ```bash
  security unlock-keychain ~/Library/Keychains/login.keychain-db
  ```
- **"code object is not signed at all"**: Re-run `codesign --force`

### JIT Not Working
- Verify `com.apple.security.cs.allow-jit` is in entitlements:
  ```bash
  codesign -d --entitlements - RPCS3.app
  ```
- Ensure provisioning profile includes JIT capability

### TestFlight Upload Rejected
- Check that certificate is **Distribution** (not Developer ID)
- Confirm App ID matches bundle identifier
- Upload dSYM separately via App Store Connect

---

## References

- [Code Signing Guide](https://developer.apple.com/documentation/xcode/code-signing)
- [Hardened Runtime](https://developer.apple.com/documentation/security/hardened_runtime)
- [TestFlight](https://developer.apple.com/testflight/)
- [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
