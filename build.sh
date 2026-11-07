#!/usr/bin/env bash
# xpenses build multiplexer: ./build.sh [build|run|test|archive|generate] [options] [-- app arguments]
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

usage() {
  cat <<'EOF'
Usage: ./build.sh [command] [options] [-- app arguments]

Commands:
  build      Generate the project and build (default)
  run        Build, install and launch on a simulator or the paired iPhone
  test       Run unit tests on a simulator
  archive    Archive a Release build (--archive-path PATH)
  generate   Only run XcodeGen

Options:
  --configuration NAME   Debug (default) or Release
  --simulator-id UDID    Simulator to use (default: "xpenses 27", then any booted iPhone)
  --ios VERSION          Pick the "xpenses <major>" simulator for this iOS major version, e.g. 26
  --device               Use the paired physical iPhone
  --device-id ID         Use this physical device
  --derived-data PATH    DerivedData location (default: .build/DerivedData/<xcode build>)
  --no-code-signing      Build without signing (simulator only)
  --skip-build           run: reuse the last product
  --archive-path PATH    archive: output .xcarchive
  --full-output          Print the whole xcodebuild stream
  -h, --help             This help
EOF
}

COMMAND="build"
if [[ $# -gt 0 && "$1" != -* ]]; then COMMAND="$1"; shift; fi

CONFIGURATION="Debug"
SIMULATOR_ID=""
IOS_MAJOR=""
USE_DEVICE=0
DEVICE_ID=""
DERIVED_DATA=""
NO_SIGNING=0
SKIP_BUILD=0
ARCHIVE_PATH=""
FULL_OUTPUT=0
LAUNCH_ARGUMENTS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --configuration) CONFIGURATION="$2"; shift ;;
    --simulator-id) SIMULATOR_ID="$2"; shift ;;
    --ios) IOS_MAJOR="$2"; shift ;;
    --device) USE_DEVICE=1 ;;
    --device-id) USE_DEVICE=1; DEVICE_ID="$2"; shift ;;
    --derived-data) DERIVED_DATA="$2"; shift ;;
    --no-code-signing) NO_SIGNING=1 ;;
    --skip-build) SKIP_BUILD=1 ;;
    --archive-path) ARCHIVE_PATH="$2"; shift ;;
    --full-output) FULL_OUTPUT=1 ;;
    -h|--help) usage; exit 0 ;;
    --) shift; LAUNCH_ARGUMENTS=("$@"); break ;;
    *) echo "error: unknown option '$1'" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

SCHEME="xpenses"
BUNDLE_ID="com.levochkaa.xpenses"
XCODE_BUILD="$(xcodebuild -version | awk '/Build version/ {print $3}')"
DERIVED_DATA="${DERIVED_DATA:-$ROOT_DIR/.build/DerivedData/$XCODE_BUILD}"
LOG_DIR="$ROOT_DIR/.build/logs/xcodebuild"
mkdir -p "$LOG_DIR"

generate() {
  command -v xcodegen >/dev/null || { echo "error: xcodegen is not installed (brew install xcodegen)" >&2; exit 1; }
  xcodegen generate --quiet --spec "$ROOT_DIR/project.yml"
}

pick_simulator() {
  [[ -n "$SIMULATOR_ID" ]] && return
  local name="xpenses ${IOS_MAJOR:-27}"
  SIMULATOR_ID="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
name = sys.argv[1]
devices = [d for r in json.load(sys.stdin)["devices"].values() for d in r]
match = [d for d in devices if d["name"] == name] or [d for d in devices if d["state"] == "Booted" and "iPhone" in d["name"]]
print(match[0]["udid"] if match else "")
' "$name")"
  if [[ -z "$SIMULATOR_ID" ]]; then
    echo "error: no simulator named '$name' and no booted iPhone; pass --simulator-id" >&2
    exit 1
  fi
}

pick_device() {
  [[ -n "$DEVICE_ID" ]] && return
  DEVICE_ID="$(xcrun devicectl list devices 2>/dev/null | awk '/physical/ && /connected/ && /iPhone/ {for (i = 1; i <= NF; i++) if ($i ~ /^[0-9A-F]{8}-[0-9A-F]{16}$/) {print $i; exit}}')"
  if [[ -z "$DEVICE_ID" ]]; then
    echo "error: no connected iPhone; pass --device-id" >&2
    exit 1
  fi
}

run_xcodebuild() {
  local log="$LOG_DIR/$(date +%Y%m%d-%H%M%S)-$COMMAND.log"
  echo "[build.sh] xcodebuild $COMMAND ($CONFIGURATION) → log: $log"
  set +e
  if [[ $FULL_OUTPUT -eq 1 ]]; then
    xcodebuild "$@" 2>&1 | tee "$log"
  else
    xcodebuild "$@" 2>&1 | tee "$log" | "$ROOT_DIR/script/compact_xcodebuild_output.sh" "$log"
  fi
  local status=${PIPESTATUS[0]}
  set -e
  local warnings
  warnings="$({ grep -E '(^|: )warning: ' "$log" || true; } | { grep -v 'appintentsmetadataprocessor' || true; } | sort -u | wc -l | tr -d ' ')"
  echo "[build.sh] warnings: $warnings"
  return "$status"
}

destination() {
  if [[ $USE_DEVICE -eq 1 ]]; then
    pick_device
    echo "id=$DEVICE_ID"
  else
    pick_simulator
    echo "id=$SIMULATOR_ID"
  fi
}

build() {
  local dest
  dest="$(destination)"
  local args=(-project xpenses.xcodeproj -scheme "$SCHEME" -configuration "$CONFIGURATION" -destination "$dest" -derivedDataPath "$DERIVED_DATA")
  if [[ $USE_DEVICE -eq 1 ]]; then
    args+=(-allowProvisioningUpdates -allowProvisioningDeviceRegistration)
  elif [[ $NO_SIGNING -eq 1 ]]; then
    args+=(CODE_SIGNING_ALLOWED=NO)
  fi
  run_xcodebuild "${args[@]}" build
}

product_path() {
  local platform="iphonesimulator"
  [[ $USE_DEVICE -eq 1 ]] && platform="iphoneos"
  echo "$DERIVED_DATA/Build/Products/$CONFIGURATION-$platform/xpenses.app"
}

run_app() {
  local app
  app="$(product_path)"
  [[ -d "$app" ]] || { echo "error: no product at $app; build first" >&2; exit 1; }
  if [[ $USE_DEVICE -eq 1 ]]; then
    pick_device
    xcrun devicectl device install app --device "$DEVICE_ID" "$app"
    xcrun devicectl device process launch --terminate-existing --device "$DEVICE_ID" -- "$BUNDLE_ID" ${LAUNCH_ARGUMENTS[@]+"${LAUNCH_ARGUMENTS[@]}"}
  else
    pick_simulator
    xcrun simctl boot "$SIMULATOR_ID" >/dev/null 2>&1 || true
    "$ROOT_DIR/script/simulator_boot_status.sh" --simulator-id "$SIMULATOR_ID" --timeout-seconds 120
    xcrun simctl install "$SIMULATOR_ID" "$app"
    xcrun simctl launch --terminate-running-process "$SIMULATOR_ID" "$BUNDLE_ID" ${LAUNCH_ARGUMENTS[@]+"${LAUNCH_ARGUMENTS[@]}"}
  fi
}

case "$COMMAND" in
  generate) generate ;;
  build) generate; build ;;
  run)
    if [[ $SKIP_BUILD -eq 0 ]]; then generate; build; fi
    run_app
    ;;
  test)
    generate
    pick_simulator
    run_xcodebuild -project xpenses.xcodeproj -scheme "$SCHEME" -destination "id=$SIMULATOR_ID" \
      -derivedDataPath "$DERIVED_DATA" CODE_SIGNING_ALLOWED=NO test
    ;;
  archive)
    [[ -n "$ARCHIVE_PATH" ]] || { echo "error: archive needs --archive-path" >&2; exit 2; }
    generate
    CONFIGURATION="Release"
    run_xcodebuild -project xpenses.xcodeproj -scheme "$SCHEME" -configuration Release \
      -destination "generic/platform=iOS" -derivedDataPath "$DERIVED_DATA" \
      -allowProvisioningUpdates -archivePath "$ARCHIVE_PATH" archive
    ;;
  *) echo "error: unknown command '$COMMAND'" >&2; usage >&2; exit 2 ;;
esac
