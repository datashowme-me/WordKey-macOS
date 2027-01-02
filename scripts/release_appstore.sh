#!/usr/bin/env bash
set -euo pipefail

# App Store Connect 归档 / 导出 / 上传（Mac App Store + iPadOS 通用版）
#
# 用法：
#   ./scripts/release_appstore.sh              # 归档 + 导出 .ipa / .pkg 到 build/appstore
#   UPLOAD=1 ./scripts/release_appstore.sh     # 归档 + 导出并直接上传 App Store Connect
#   PLATFORM=ios ./scripts/release_appstore.sh # 只处理某一个平台（ios | macos | both，默认 both）
#   SKIP_ARCHIVE=1 ./scripts/release_appstore.sh  # 复用已有 .xcarchive，只重新导出/上传
#
# 前置条件：Xcode 已登录 Apple Developer 账号（Team 7T5TZY885W），且 App Store Connect
# 已创建 bundle id 为 me.datashowme.fountype 的多平台 App 记录（上传步骤需要）。

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build/appstore"
EXPORT_OPTIONS="$ROOT_DIR/Config/ExportOptions-AppStore.plist"
PLATFORM="${PLATFORM:-both}"
UPLOAD="${UPLOAD:-0}"
SKIP_ARCHIVE="${SKIP_ARCHIVE:-0}"
TEAM_ID="7T5TZY885W"

# 优先使用完整 Xcode 工具链（命令行工具链缺少 SwiftUI 宏插件，无法构建）
if [[ -d /Applications/Xcode.app/Contents/Developer ]]; then
  export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
fi
export PATH="$DEVELOPER_DIR/usr/bin:$PATH"

if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find xcodebuild >/dev/null 2>&1; then
  echo "错误：需要完整 Xcode（当前 xcode-select 指向 $(xcode-select -p 2>/dev/null || echo 未设置)）" >&2
  echo "      sudo xcode-select -s /Applications/Xcode.app/Contents/Developer" >&2
  exit 1
fi

mkdir -p "$BUILD_DIR"

# 依据是否上传，生成临时 ExportOptions（destination = export | upload）
make_export_options() {
  local out="$1"
  local destination="export"
  [[ "$UPLOAD" == "1" ]] && destination="upload"
  cp "$EXPORT_OPTIONS" "$out"
  /usr/libexec/PlistBuddy -c "Set :destination $destination" "$out" >/dev/null
  /usr/libexec/PlistBuddy -c "Set :teamID $TEAM_ID" "$out" >/dev/null
}

archive_and_export() {
  local platform="$1"        # ios | macos
  local destination="$2"     # generic/platform=iOS | generic/platform=macOS
  local archive_path="$BUILD_DIR/Fountype-$platform.xcarchive"
  local export_path="$BUILD_DIR/$platform"
  local export_plist="$BUILD_DIR/ExportOptions-$platform.plist"

  if [[ "$SKIP_ARCHIVE" != "1" ]]; then
    echo "==> [$platform] Archiving..."
    rm -rf "$archive_path"
    local log="$BUILD_DIR/archive-$platform.log"
    set +e
    xcodebuild \
      -project "$ROOT_DIR/Fountype.xcodeproj" \
      -scheme Fountype \
      -destination "$destination" \
      -configuration Release \
      -archivePath "$archive_path" \
      -allowProvisioningUpdates \
      archive >"$log" 2>&1
    local rc=$?
    set -e
    grep -E "Signing Identity|Provisioning Profile|error:|ARCHIVE (SUCCEEDED|FAILED)" "$log" || true
    if [[ $rc -ne 0 || ! -d "$archive_path" ]]; then
      echo "错误：[$platform] 归档失败，完整日志：$log" >&2
      exit 1
    fi
  fi

  echo "==> [$platform] Exporting (destination=$([[ "$UPLOAD" == "1" ]] && echo upload || echo export))..."
  rm -rf "$export_path"
  make_export_options "$export_plist"
  local export_log="$BUILD_DIR/export-$platform.log"
  set +e
  xcodebuild \
    -exportArchive \
    -archivePath "$archive_path" \
    -exportPath "$export_path" \
    -exportOptionsPlist "$export_plist" \
    -allowProvisioningUpdates >"$export_log" 2>&1
  local export_rc=$?
  set -e
  grep -E "Exported|Upload|error:|EXPORT (SUCCEEDED|FAILED)" "$export_log" || true
  if [[ $export_rc -ne 0 ]]; then
    echo "错误：[$platform] 导出/上传失败，完整日志：$export_log" >&2
    if [[ "$UPLOAD" == "1" ]] && grep -q "App record with bundle identifier" "$export_log"; then
      echo "      提示：App Store Connect 里还没有 me.datashowme.fountype 的 App 记录，" >&2
      echo "      请先按 docs/appstore/ASC_METADATA.md 第 0 节建好多平台 App 记录，再重新运行 UPLOAD=1。" >&2
    fi
    exit 1
  fi

  if [[ "$UPLOAD" != "1" ]]; then
    ls -lh "$export_path" | grep -E "\.ipa|\.pkg" || true
  fi
}

case "$PLATFORM" in
  ios)   archive_and_export ios   "generic/platform=iOS" ;;
  macos) archive_and_export macos "generic/platform=macOS" ;;
  both)
    archive_and_export ios   "generic/platform=iOS"
    archive_and_export macos "generic/platform=macOS"
    ;;
  *) echo "未知 PLATFORM: $PLATFORM（可用：ios | macos | both）" >&2; exit 1 ;;
esac

echo "==> 完成。产物目录：$BUILD_DIR"
