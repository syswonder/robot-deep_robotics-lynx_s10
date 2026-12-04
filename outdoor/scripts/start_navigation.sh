#!/usr/bin/env bash
# 在山猫执行：启动服务、自动加载地图并报告可导航状态，不控制底盘。
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/environment.sh
# 启动锁挂在 fd 9 上：exec 之后只剩 Python 一个进程，
# Ctrl+C / SIGTERM 直接落到它身上，不再出现"只杀了 flock"的半停状态。
exec 9>run/boot.lock
flock -n 9 || { echo '已有服务在运行（run/boot.lock 被占用）。' >&2; exit 1; }
exec "$LYNX_PYTHON" -u scripts/start_navigation.py
