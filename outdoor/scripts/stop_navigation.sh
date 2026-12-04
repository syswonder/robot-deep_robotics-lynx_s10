#!/usr/bin/env bash
# 在山猫执行：彻底停止室外导航服务，不留半停状态。
set -uo pipefail
cd "$(dirname "$0")/.."
source scripts/environment.sh >/dev/null 2>&1

wrapper='scripts/start_navigation[.]py'
boot='rbnx[ ]boot'
leftovers='start_navigation[.]py|rbnx[ ]boot|robonix[-]atlas|robonix[-]soma|robonix[-]executor|outdoor_nav[.]|localization_outdoor|outdoor_mapping|scene_service'

if pgrep -f "$wrapper" >/dev/null; then
  pkill -INT -f "$wrapper" || true
  for _ in $(seq 1 30); do
    pgrep -f "$wrapper" >/dev/null || break
    sleep 2
  done
fi
if pgrep -f "$boot" >/dev/null; then
  if [ -f rbnx-boot/state.json ]; then
    timeout 90 rbnx shutdown -f robonix_manifest.yaml || true
  else
    sleep 3
  fi
fi
sleep 2
if pgrep -af "$leftovers" | grep -v pgrep >/dev/null; then
  echo '仍有进程未退出（未自动强杀，请人工确认）：' >&2
  pgrep -af "$leftovers" | grep -v pgrep >&2
  exit 1
fi
echo '服务已完全停止。'
