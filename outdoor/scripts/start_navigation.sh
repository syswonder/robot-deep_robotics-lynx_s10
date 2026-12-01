#!/usr/bin/env bash
# 在山猫执行：启动服务、自动加载地图并报告可导航状态，不控制底盘。
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/environment.sh
# 启动锁用于防止重复运行服务。
exec flock -n run/boot.lock "$LYNX_PYTHON" -u scripts/start_navigation.py
