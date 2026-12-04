#!/bin/zsh
set -euo pipefail

echo "==> 正在卸载 LexKit..."
rm -f "$HOME/.local/bin/lexkit"
rm -rf "$HOME/Library/Services/合成身份证 PDF.workflow"
rm -rf "$HOME/Library/Services/转为扫描件 OCR PDF.workflow"

TMP_PBS="$(mktemp /tmp/lexkit-uninst-pbs.XXXXXX.plist)"
if /usr/bin/defaults export pbs "$TMP_PBS" 2>/dev/null && [ -s "$TMP_PBS" ]; then
  for NAME in "合成身份证 PDF" "转为扫描件 OCR PDF"; do
    KEY="(null) - ${NAME} - runWorkflowAsService"
    /usr/libexec/PlistBuddy -c "Delete :NSServicesStatus:${KEY}" "$TMP_PBS" 2>/dev/null || true
  done
  /usr/bin/defaults import pbs "$TMP_PBS" 2>/dev/null || true
fi
rm -f "$TMP_PBS"

/System/Library/CoreServices/pbs -flush 2>/dev/null || true
/System/Library/CoreServices/pbs -update 2>/dev/null || true

echo "✅ LexKit 已卸载完成。"
