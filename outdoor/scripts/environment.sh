#!/usr/bin/env bash
# 在山猫上用 source 加载，再运行 rbnx build/boot/shutdown。
OUTDOOR_DEPLOY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# ROS 的环境脚本可能读取未定义变量；退出函数时自动恢复 Shell 选项。
_outdoor_load_ros() {
  local -
  set +u
  unset PYTHONPATH AMENT_PREFIX_PATH CMAKE_PREFIX_PATH COLCON_PREFIX_PATH
  source "$ROS_SETUP" && source "$DRDDS_SETUP" && source "$RSLIDAR_WS/install/setup.bash"
}
export ROS_SETUP="${ROS_SETUP:-/opt/ros/humble/setup.bash}"
export DRDDS_SETUP="${DRDDS_SETUP:-$HOME/drdds_build_ws/install/setup.bash}"
export RSLIDAR_WS="${RSLIDAR_WS:-$HOME/rslidar_ws}"
if _outdoor_load_ros; then
  unset -f _outdoor_load_ros
else
  unset -f _outdoor_load_ros
  return 1
fi

# 与同步脚本保持一致，直接使用统一工作区内的源码。
export ROBONIX_HOME="$OUTDOOR_DEPLOY_ROOT/.robonix"
export OUTDOOR_PACKAGES_ROOT="$(cd "$OUTDOOR_DEPLOY_ROOT/../.." && pwd)"
export ROBONIX_SOURCE_PATH="$OUTDOOR_PACKAGES_ROOT/robonix"
export OUTDOOR_DEPLOY_ROOT
# 同步脚本保存端口，每次加载环境时读取，避免旧终端继续使用旧端口。
SCENE_WEB_PORT=50108
if [[ -f "$OUTDOOR_DEPLOY_ROOT/run/scene.port" ]]; then
  read -r SCENE_WEB_PORT < "$OUTDOOR_DEPLOY_ROOT/run/scene.port" || return 1
fi
if [[ ! "$SCENE_WEB_PORT" =~ ^[0-9]{1,5}$ ]] ||
   (( 10#$SCENE_WEB_PORT < 1 || 10#$SCENE_WEB_PORT > 65535 )); then
  echo 'SCENE_WEB_PORT 必须是 1～65535 的整数。' >&2
  return 1
fi
export SCENE_WEB_PORT
export PATH="$OUTDOOR_DEPLOY_ROOT/bin:$OUTDOOR_DEPLOY_ROOT/.venv/bin:$HOME/.cargo/bin:$HOME/.local/bin:$PATH"
# rbnx 默认先查 ~/.cargo/bin，显式指定本次部署编译的代码生成工具。
export ROBONIX_CODEGEN_BIN="$OUTDOOR_DEPLOY_ROOT/bin/robonix-codegen"
export PYTHONPATH="$OUTDOOR_PACKAGES_ROOT/service-map-outdoor-rbnx:$OUTDOOR_PACKAGES_ROOT/service-navigation-outdoor-rbnx:$ROBONIX_SOURCE_PATH/system/scene:$ROBONIX_SOURCE_PATH/pylib/robonix-api:${PYTHONPATH:-}"
export ROS_DOMAIN_ID=80 ROS_LOCALHOST_ONLY=0 RMW_IMPLEMENTATION=rmw_fastrtps_cpp
export ROBONIX_ATLAS=127.0.0.1:51551
export LYNX_PYTHON="$OUTDOOR_DEPLOY_ROOT/.venv/bin/python"
export G70_PYTHON="$LYNX_PYTHON" WIT_PYTHON="$LYNX_PYTHON"
export LOCALIZATION_PYTHON="$LYNX_PYTHON" OUTDOOR_SERVICE_PYTHON="$LYNX_PYTHON"
export OUTDOOR_MAP_PYTHON="$LYNX_PYTHON" RBNX_CODEGEN_PYTHON="$LYNX_PYTHON"
export ROBONIX_DRIVER_INIT_TIMEOUT_S=180 OPENBLAS_NUM_THREADS=1
mkdir -p "$OUTDOOR_DEPLOY_ROOT/run"
if [[ -f "$OUTDOOR_DEPLOY_ROOT/config/secrets.json" ]]; then
  _outdoor_secrets="$("$LYNX_PYTHON" - "$OUTDOOR_DEPLOY_ROOT/config/secrets.json" <<'PY'
import json,os,shlex,sys
p=sys.argv[1]
if os.stat(p).st_mode&0o077:raise SystemExit('config/secrets.json must have mode 600')
v=json.load(open(p))
for key,value in v.items():
    if key!='NTRIP_PASSWORD' or not isinstance(value,str):raise SystemExit('Unsupported secret key/type')
    print('export '+key+'='+shlex.quote(value))
PY
)" || return 1
  eval "$_outdoor_secrets"
  unset _outdoor_secrets
fi
