#!/bin/zsh
set -euo pipefail

echo "==> 正在卸载 LexKit..."
WARMUP_PLIST="$HOME/Library/LaunchAgents/com.lexkit.warmup.plist"
if [ -f "$WARMUP_PLIST" ]; then
  /bin/launchctl bootout "gui/$(id -u)" "$WARMUP_PLIST" 2>/dev/null || true
  rm -f "$WARMUP_PLIST"
fi
rm -f "$HOME/.local/bin/lexkit"
rm -rf "$HOME/.local/share/lexkit"
rm -rf "$HOME/Library/Services/合成身份证 PDF.workflow"
rm -rf "$HOME/Library/Services/转为扫描件 OCR PDF.workflow"

TMP_PBS="$(mktemp /tmp/lexkit-uninst-pbs.XXXXXX.plist)"
if /usr/bin/defaults export pbs "$TMP_PBS" 2>/dev/null && [ -s "$TMP_PBS" ]; then
  /usr/bin/osascript -l JavaScript - "$TMP_PBS" << 'JXA'
ObjC.import('Foundation');
function run(argv) {
  var path = argv[0];
  var data = $.NSData.dataWithContentsOfFile(path);
  var root = $.NSPropertyListSerialization.propertyListWithDataOptionsFormatError(
    data, $.NSPropertyListMutableContainersAndLeaves, null, null
  );
  if (!root || !root.isKindOfClass($.NSMutableDictionary)) return;
  var status = root.objectForKey('NSServicesStatus');
  if (status && status.isKindOfClass($.NSMutableDictionary)) {
    var names = ['合成身份证 PDF', '转为扫描件 OCR PDF'];
    for (var i = 0; i < names.length; i++) {
      status.removeObjectForKey('(null) - ' + names[i] + ' - runWorkflowAsService');
    }
    var outData = $.NSPropertyListSerialization.dataWithPropertyListFormatOptionsError(
      root, $.NSPropertyListXMLFormat_v1_0, 0, null
    );
    outData.writeToFileAtomically(path, true);
  }
}
JXA
  /usr/bin/defaults import pbs "$TMP_PBS" 2>/dev/null || true
fi
rm -f "$TMP_PBS"

/System/Library/CoreServices/pbs -flush 2>/dev/null || true
/System/Library/CoreServices/pbs -update 2>/dev/null || true

echo "✅ LexKit 已卸载完成。"
