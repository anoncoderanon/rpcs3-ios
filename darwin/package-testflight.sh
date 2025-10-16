#!/bin/sh -eu

# Packages the macOS build artifacts into a TestFlight-friendly IPA bundle
# and accompanying symbol archive suitable for upload through App Store Connect.

PROJECT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
APP_PATH="$PROJECT_ROOT/build/bin/RPCS3.app"
DSYM_PATH="$PROJECT_ROOT/build/bin/RPCS3.app.dSYM"
ARTIFACT_DIR="${BUILD_ARTIFACTSTAGINGDIRECTORY:-$PROJECT_ROOT/artifacts}"
OUTPUT_DIR="$ARTIFACT_DIR/testflight"

if [ ! -d "$APP_PATH" ]; then
    echo "Expected macOS app bundle at $APP_PATH but it was not found." >&2
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

COMM_TAG=$(awk '/version{.*}/ { printf("%d.%d.%d", $5, $6, $7) }' "$PROJECT_ROOT/rpcs3/rpcs3_version.cpp")
COMM_COUNT=$(git -C "$PROJECT_ROOT" rev-list --count HEAD)
COMM_HASH=$(git -C "$PROJECT_ROOT" rev-parse --short=8 HEAD)
VERSION_STAMP="${COMM_TAG}-${COMM_COUNT}-${COMM_HASH}"

IPA_TEMP_DIR=$(mktemp -d /tmp/rpcs3-ipa-XXXXXX)
PAYLOAD_DIR="$IPA_TEMP_DIR/Payload"
mkdir -p "$PAYLOAD_DIR"

# Copy the signed app bundle into the IPA payload.
cp -R "$APP_PATH" "$PAYLOAD_DIR/"

IPA_PATH="$OUTPUT_DIR/RPCS3-${VERSION_STAMP}.ipa"
(
    cd "$IPA_TEMP_DIR"
    /usr/bin/zip -qry "$IPA_PATH" Payload
)

rm -rf "$IPA_TEMP_DIR"

echo "Created IPA at $IPA_PATH"

SYMBOLS_PATH=""
SYMBOLS_BASENAME=""
if [ -d "$DSYM_PATH" ]; then
    SYMBOLS_PATH="$OUTPUT_DIR/RPCS3-${VERSION_STAMP}.dSYM.zip"
    ditto -c -k --sequesterRsrc --keepParent "$DSYM_PATH" "$SYMBOLS_PATH"
    SYMBOLS_BASENAME=$(basename "$SYMBOLS_PATH")
    echo "Packaged dSYM archive at $SYMBOLS_PATH"
else
    echo "Warning: dSYM bundle not found at $DSYM_PATH; skipping symbol packaging." >&2
fi

# Emit upload context metadata to help automation tooling.
cat > "$OUTPUT_DIR/RPCS3-${VERSION_STAMP}-upload.json" <<JSON
{
  "version": "${COMM_TAG}",
  "build_number": "${COMM_COUNT}",
  "commit": "${COMM_HASH}",
  "ipa_path": "$(basename "$IPA_PATH")",
  "dsym_path": "${SYMBOLS_BASENAME}"
}
JSON

# Provide a short README for the artifact consumers.
cat > "$OUTPUT_DIR/README.txt" <<EOF
RPCS3 TestFlight Build
----------------------
Version: ${COMM_TAG}
Build:   ${COMM_COUNT}
Commit:  ${COMM_HASH}

Artifacts:
- $(basename "$IPA_PATH")
- ${SYMBOLS_BASENAME:-<no symbols>}
- RPCS3-${VERSION_STAMP}-upload.json (metadata for automation)

The IPA contains the signed macOS bundle prepared with the hardened runtime
(entitlements: darwin/RPCS3.entitlements) and an embedded provisioning profile
when provided through CI secrets. The dSYM archive can be uploaded to App Store
Connect along with the IPA to enable symbolicated crash reports.
EOF
