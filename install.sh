#!/bin/zsh
set -euo pipefail

REPO="Essaim8/LexKit-Releases"
ASSET_NAME="LexKit-macos-universal.tar.gz"
SHA_NAME="${ASSET_NAME}.sha256"
DOWNLOAD_BASE="https://github.com/${REPO}/releases/latest/download"

BIN_DIR="$HOME/.local/bin"
SHARE_DIR="$HOME/.local/share/lexkit"
SERVICES_DIR="$HOME/Library/Services"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "错误：LexKit 仅支持 macOS（需要 macOS 14 及以上版本）。" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d /tmp/lexkit-install.XXXXXX)"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

echo "==> 1. 正在下载 LexKit 最新版（通用架构，支持 Apple Silicon & Intel Mac）..."
if ! /usr/bin/curl -fsSL --connect-timeout 15 --retry 2 "${DOWNLOAD_BASE}/${ASSET_NAME}" -o "${TMP_DIR}/${ASSET_NAME}"; then
  echo "下载失败：无法连接 GitHub，请检查网络或代理后重试。" >&2
  exit 1
fi

if /usr/bin/curl -fsSL --connect-timeout 10 "${DOWNLOAD_BASE}/${SHA_NAME}" -o "${TMP_DIR}/${SHA_NAME}" 2>/dev/null; then
  EXPECTED_SHA="$(awk '{print $1}' "${TMP_DIR}/${SHA_NAME}")"
  ACTUAL_SHA="$(/usr/bin/shasum -a 256 "${TMP_DIR}/${ASSET_NAME}" | awk '{print $1}')"
  if [ -n "$EXPECTED_SHA" ] && [ "$EXPECTED_SHA" != "$ACTUAL_SHA" ]; then
    echo "错误：安装包校验失败（SHA-256 不匹配），已中止安装。" >&2
    exit 1
  fi
fi

echo "==> 2. 正在安装 LexKit 命令与访达右键「快速操作」..."
/usr/bin/tar -xzf "${TMP_DIR}/${ASSET_NAME}" -C "${TMP_DIR}"

mkdir -p "$BIN_DIR" "$SHARE_DIR" "$SERVICES_DIR"
cp -f "${TMP_DIR}/payload/bin/lexkit" "${BIN_DIR}/lexkit"
chmod +x "${BIN_DIR}/lexkit"
/usr/bin/xattr -dr com.apple.quarantine "${BIN_DIR}/lexkit" 2>/dev/null || true

if [ -d "${TMP_DIR}/payload/share/UVDoc.mlmodelc" ]; then
  rm -rf "${SHARE_DIR}/UVDoc.mlmodelc"
  cp -R "${TMP_DIR}/payload/share/UVDoc.mlmodelc" "${SHARE_DIR}/UVDoc.mlmodelc"
  [ -f "${TMP_DIR}/payload/share/LICENSE-UVDoc" ] && cp -f "${TMP_DIR}/payload/share/LICENSE-UVDoc" "${SHARE_DIR}/LICENSE-UVDoc"
  /usr/bin/xattr -dr com.apple.quarantine "${SHARE_DIR}/UVDoc.mlmodelc" 2>/dev/null || true
fi

for WF in "合成身份证 PDF.workflow" "转为扫描件 OCR PDF.workflow"; do
  rm -rf "${SERVICES_DIR}/${WF}"
  cp -R "${TMP_DIR}/payload/workflows/${WF}" "${SERVICES_DIR}/${WF}"
  /usr/bin/xattr -dr com.apple.quarantine "${SERVICES_DIR}/${WF}" 2>/dev/null || true
done

echo "==> 3. 正在注册并启用访达「快速操作」..."
TMP_PBS="${TMP_DIR}/pbs.plist"
if ! /usr/bin/defaults export pbs "$TMP_PBS" 2>/dev/null || [ ! -s "$TMP_PBS" ]; then
  cat << 'XML' > "$TMP_PBS"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict/></plist>
XML
fi

/usr/bin/osascript -l JavaScript - "$TMP_PBS" << 'JXA'
ObjC.import('Foundation');
function run(argv) {
  var path = argv[0];
  var data = $.NSData.dataWithContentsOfFile(path);
  var root = $.NSPropertyListSerialization.propertyListWithDataOptionsFormatError(
    data, $.NSPropertyListMutableContainersAndLeaves, null, null
  );
  if (!root || !root.isKindOfClass($.NSMutableDictionary)) {
    root = $.NSMutableDictionary.dictionary;
  }
  var status = root.objectForKey('NSServicesStatus');
  if (!status || !status.isKindOfClass($.NSMutableDictionary)) {
    status = $.NSMutableDictionary.dictionary;
    root.setObjectForKey(status, 'NSServicesStatus');
  }
  var names = ['合成身份证 PDF', '转为扫描件 OCR PDF'];
  for (var i = 0; i < names.length; i++) {
    var key = '(null) - ' + names[i] + ' - runWorkflowAsService';
    var entry = status.objectForKey(key);
    if (!entry || !entry.isKindOfClass($.NSMutableDictionary)) {
      entry = $.NSMutableDictionary.dictionary;
      status.setObjectForKey(entry, key);
    }
    var modes = entry.objectForKey('presentation_modes');
    if (!modes || !modes.isKindOfClass($.NSMutableDictionary)) {
      modes = $.NSMutableDictionary.dictionary;
      entry.setObjectForKey(modes, 'presentation_modes');
    }
    modes.setObjectForKey($(true), 'ContextMenu');
    modes.setObjectForKey($(true), 'FinderPreview');
    modes.setObjectForKey($(true), 'ServicesMenu');
    modes.setObjectForKey($(false), 'TouchBar');
  }
  var outData = $.NSPropertyListSerialization.dataWithPropertyListFormatOptionsError(
    root, $.NSPropertyListXMLFormat_v1_0, 0, null
  );
  outData.writeToFileAtomically(path, true);
}
JXA
/usr/bin/defaults import pbs "$TMP_PBS"

/System/Library/CoreServices/pbs -flush 2>/dev/null || true
/System/Library/CoreServices/pbs -update 2>/dev/null || true

echo "==> 4. 配置登录静默预热（消除重启后首次冷启动，跑完即退 0 MB 常驻）..."
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
WARMUP_PLIST="${LAUNCH_AGENTS_DIR}/com.lexkit.warmup.plist"
mkdir -p "$LAUNCH_AGENTS_DIR"
cat << EOF > "$WARMUP_PLIST"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>com.lexkit.warmup</string>
	<key>ProgramArguments</key>
	<array>
		<string>${BIN_DIR}/lexkit</string>
		<string>warmup</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<false/>
	<key>ProcessType</key>
	<string>Background</string>
	<key>LowPriorityIO</key>
	<true/>
	<key>Nice</key>
	<integer>10</integer>
	<key>StandardOutPath</key>
	<string>/dev/null</string>
	<key>StandardErrorPath</key>
	<string>/dev/null</string>
</dict>
</plist>
EOF
/bin/launchctl bootout "gui/$(id -u)" "$WARMUP_PLIST" 2>/dev/null || true
/bin/launchctl bootstrap "gui/$(id -u)" "$WARMUP_PLIST" 2>/dev/null || true

VERSION="$("${BIN_DIR}/lexkit" version 2>/dev/null || echo 'LexKit')"
echo ""
echo "✅ ${VERSION} 安装成功！（纯本地离线运行，零数据上传）"
echo ""
echo "使用方法（在访达中操作）："
echo "  1. 选中 2 张身份证照片 → 右键「快速操作」→「合成身份证 PDF」"
echo "  2. 选中 1 张或多张图片（或整个图片文件夹）→ 右键「快速操作」→「转为扫描件 OCR PDF」"
echo ""
echo "提示：如刚装完右键菜单尚未刷新，按住 Option + 右键点程序坞「访达」选「重新开启」即可立即生效。"
