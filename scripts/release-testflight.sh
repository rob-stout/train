#!/bin/bash
#
# release-testflight.sh — Build, archive, export, and upload Train to TestFlight.
# Adapted from Hopscotch's release script (same team, same API key).
#
# Usage:
#   ./scripts/release-testflight.sh                  # Use current version + auto-bump build number
#   ./scripts/release-testflight.sh --no-bump        # Use current version + build (must be unique)
#   ./scripts/release-testflight.sh --version 1.2.0  # Set marketing version, auto-bump build
#   ./scripts/release-testflight.sh --no-commit      # Skip auto-commit/push of the version bump
#
# Requirements:
#   - xcodegen installed (brew install xcodegen)
#   - DEVELOPMENT_TEAM, ASC_KEY_ID and ASC_ISSUER_ID set in the environment,
#     or in a gitignored scripts/.env (see scripts/.env.example)
#   - App Store Connect API key at
#     ~/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8
#   - The Train app record must exist in App Store Connect (bundle id com.robstout.train)
#
# Signing notes (inherited from Hopscotch, they apply verbatim here):
#   - DEVELOPMENT_TEAM must be the *program* team — required for App Groups
#     and HealthKit; a personal team silently strips entitlements, so never
#     use one for distribution
#   - The watch app + complications extension ride inside the iOS archive
#   - xcodegen MUST run AFTER any project.yml change, BEFORE archiving
#

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_YML="$REPO_ROOT/project.yml"
XCODEPROJ="$REPO_ROOT/Train.xcodeproj"
SCHEME="Train"
ARCHIVE_DIR="$REPO_ROOT/build"
ARCHIVE_PATH="$ARCHIVE_DIR/Train.xcarchive"
EXPORT_PATH="$ARCHIVE_DIR/export"
EXPORT_OPTIONS_PLIST="$ARCHIVE_DIR/ExportOptions.plist"

# Account identifiers come from the environment so they stay out of a public
# repo. Set them in your shell profile, or in a gitignored scripts/.env which
# is sourced below. The .p8 private key is never in the repo either way.
[[ -f "$REPO_ROOT/scripts/.env" ]] && source "$REPO_ROOT/scripts/.env"

DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-}"
ASC_KEY_ID="${ASC_KEY_ID:-}"
ASC_ISSUER_ID="${ASC_ISSUER_ID:-}"
ASC_KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8"

BLUE="\033[34m"; GREEN="\033[32m"; YELLOW="\033[33m"; RED="\033[31m"; RESET="\033[0m"
step()  { echo -e "\n${BLUE}==> $1${RESET}"; }
ok()    { echo -e "${GREEN}✓ $1${RESET}"; }
warn()  { echo -e "${YELLOW}⚠ $1${RESET}"; }
fail()  { echo -e "${RED}✗ $1${RESET}"; exit 1; }

BUMP_BUILD=true
NEW_VERSION=""
AUTO_COMMIT=true

while [[ $# -gt 0 ]]; do
    case $1 in
        --no-bump)   BUMP_BUILD=false; shift ;;
        --version)   NEW_VERSION="$2"; shift 2 ;;
        --no-commit) AUTO_COMMIT=false; shift ;;
        # Print the whole header block, however long it grows — a hardcoded
        # line range silently truncates help the moment a note is added.
        -h|--help)   awk 'NR>1 && /^#/ {sub(/^# ?/,""); print; next} NR>1 {exit}' "$0"; exit 0 ;;
        *)           fail "Unknown argument: $1" ;;
    esac
done

step "Preflight checks"
[[ -f "$PROJECT_YML" ]] || fail "project.yml not found at $PROJECT_YML"
for var in DEVELOPMENT_TEAM ASC_KEY_ID ASC_ISSUER_ID; do
    [[ -n "${!var}" ]] || fail "$var is not set — export it or add it to scripts/.env (see scripts/.env.example)"
done
[[ -f "$ASC_KEY_PATH" ]] || fail "App Store Connect API key not found at $ASC_KEY_PATH"
command -v xcodegen >/dev/null || fail "xcodegen not installed (brew install xcodegen)"
command -v xcodebuild >/dev/null || fail "xcodebuild not found"

cd "$REPO_ROOT"
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
[[ "$CURRENT_BRANCH" == "main" ]] || warn "Not on main branch (currently '$CURRENT_BRANCH'). Continuing anyway."
git diff-index --quiet HEAD -- || warn "Working tree has uncommitted changes. Only version bumps will be committed."
ok "Preflight passed"

step "Reading current version"
CURRENT_MARKETING=$(grep -E '^\s*MARKETING_VERSION:' "$PROJECT_YML" | head -1 | sed -E 's/.*"([^"]+)".*/\1/')
CURRENT_BUILD=$(grep -E '^\s*CURRENT_PROJECT_VERSION:' "$PROJECT_YML" | head -1 | sed -E 's/.*"([^"]+)".*/\1/')
[[ -n "$CURRENT_MARKETING" ]] || fail "Could not parse MARKETING_VERSION from project.yml"
[[ -n "$CURRENT_BUILD" ]] || fail "Could not parse CURRENT_PROJECT_VERSION from project.yml"
ok "Current: v$CURRENT_MARKETING build $CURRENT_BUILD"

if [[ -n "$NEW_VERSION" ]]; then
    step "Bumping marketing version: $CURRENT_MARKETING → $NEW_VERSION"
    sed -i '' "s/MARKETING_VERSION: \"$CURRENT_MARKETING\"/MARKETING_VERSION: \"$NEW_VERSION\"/" "$PROJECT_YML"
    CURRENT_MARKETING="$NEW_VERSION"
fi

if [[ "$BUMP_BUILD" == true ]]; then
    NEW_BUILD=$((CURRENT_BUILD + 1))
    step "Bumping build number: $CURRENT_BUILD → $NEW_BUILD"
    sed -i '' "s/CURRENT_PROJECT_VERSION: \"$CURRENT_BUILD\"/CURRENT_PROJECT_VERSION: \"$NEW_BUILD\"/" "$PROJECT_YML"
    CURRENT_BUILD="$NEW_BUILD"
fi
ok "Releasing v$CURRENT_MARKETING build $CURRENT_BUILD"

step "Regenerating Xcode project (xcodegen)"
xcodegen generate >/dev/null
ok "Project regenerated"

step "Cleaning build directory"
rm -rf "$ARCHIVE_DIR"
mkdir -p "$ARCHIVE_DIR"
ok "Build directory cleaned"

step "Archiving (this takes a few minutes)"
xcodebuild archive \
    -project "$XCODEPROJ" \
    -scheme "$SCHEME" \
    -configuration Release \
    -destination "generic/platform=iOS" \
    -archivePath "$ARCHIVE_PATH" \
    DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
    CODE_SIGN_STYLE=Automatic \
    -allowProvisioningUpdates \
    -authenticationKeyID "$ASC_KEY_ID" \
    -authenticationKeyIssuerID "$ASC_ISSUER_ID" \
    -authenticationKeyPath "$ASC_KEY_PATH" \
    -quiet \
    || fail "Archive failed"
[[ -d "$ARCHIVE_PATH" ]] || fail "Archive not created at $ARCHIVE_PATH"
ok "Archive created"

step "Generating export options"
cat > "$EXPORT_OPTIONS_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>app-store-connect</string>
    <key>teamID</key>
    <string>$DEVELOPMENT_TEAM</string>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>uploadSymbols</key>
    <true/>
    <key>stripSwiftSymbols</key>
    <true/>
    <key>destination</key>
    <string>export</string>
</dict>
</plist>
EOF
ok "Export options written"

step "Exporting archive to .ipa"
xcodebuild -exportArchive \
    -archivePath "$ARCHIVE_PATH" \
    -exportPath "$EXPORT_PATH" \
    -exportOptionsPlist "$EXPORT_OPTIONS_PLIST" \
    -allowProvisioningUpdates \
    -authenticationKeyID "$ASC_KEY_ID" \
    -authenticationKeyIssuerID "$ASC_ISSUER_ID" \
    -authenticationKeyPath "$ASC_KEY_PATH" \
    -quiet \
    || fail "Export failed"
IPA_PATH=$(find "$EXPORT_PATH" -name "*.ipa" -type f | head -1)
[[ -f "$IPA_PATH" ]] || fail "IPA not found in $EXPORT_PATH"
ok "Exported: $(basename "$IPA_PATH")"

step "Uploading to App Store Connect (TestFlight)"
xcrun altool --upload-app \
    --type ios \
    --file "$IPA_PATH" \
    --apiKey "$ASC_KEY_ID" \
    --apiIssuer "$ASC_ISSUER_ID" \
    || fail "Upload failed"
ok "Upload complete"

BUMPED_SOMETHING=false
[[ "$BUMP_BUILD" == true || -n "$NEW_VERSION" ]] && BUMPED_SOMETHING=true

if [[ "$AUTO_COMMIT" == true && "$BUMPED_SOMETHING" == true ]]; then
    step "Committing version bump"
    if git add project.yml >/dev/null 2>&1 && ! git diff --cached --quiet; then
        git commit -m "chore: bump to $CURRENT_MARKETING build $CURRENT_BUILD for TestFlight release" >/dev/null \
            && ok "Committed version bump" \
            || warn "Commit failed — stage and commit manually."
        git push >/dev/null 2>&1 && ok "Pushed to remote" || warn "Push failed or no remote — commit is local."
    else
        warn "Nothing staged (version already committed?). Skipping commit."
    fi
fi

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${GREEN}🚀  Train v$CURRENT_MARKETING build $CURRENT_BUILD uploaded to TestFlight${RESET}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""
echo "Next steps:"
echo "  1. Wait ~5-10 min for App Store Connect to process the build"
echo "  2. Internal testers get it automatically once processing completes"
echo ""
