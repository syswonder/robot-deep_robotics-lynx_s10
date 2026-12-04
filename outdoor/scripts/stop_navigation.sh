#!/usr/bin/env bash
# 在山猫执行：彻底停止室外导航服务，不留半停状态。
set -uo pipefail
cd "$(dirname "$0")/.."
source scripts/environment.sh >/dev/null 2>&1

wrapper='scripts/start_navigation[.]py'
boot='rbnx[ ]boot'
leftovers='start_navigation[.]py|rbnx[ ]boot|robonix[-]atlas|robonix[-]soma|robonix[-]executor|outdoor_nav[.]|localization_outdoor|outdoor_mapping|scene_service'
self_pid=$$

remaining() {
  ps -eo pid=,args= | awk -v me="$self_pid" '$1 != me' | grep -E "$leftovers" | grep -v grep
}

if pgrep -f "$wrapper" >/dev/null; then
  pkill -INT -f "$wrapper" || true
  for _ in $(seq 1 30); do
    pgrep -f "$wrapper" >/dev/null || break
    sleep 2
  done
fi
if [ -f rbnx-boot/state.json ] || pgrep -f "$boot" >/dev/null; then
  timeout 90 rbnx shutdown -f robonix_manifest.yaml || true
fi
sleep 2
left=$(remaining)
if [ -n "$left" ]; then
  echo '仍有进程未退出（未自动强杀，请人工确认）：' >&2
  echo "$left" >&2
  exit 1
fi
if [ -f rbnx-boot/state.json ]; then
  echo '服务已停，但 rbnx-boot/state.json 仍在，下一次启动会被拒绝。' >&2
  exit 2
fi
echo '服务已完全停止。'
