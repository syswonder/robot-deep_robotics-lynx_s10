#!/usr/bin/env python3
"""包装原生 rbnx boot，在启动五秒后报告导航状态，不控制底盘。"""
import json
import os
from pathlib import Path
import signal
import subprocess
import time
from urllib.error import URLError
from urllib.request import ProxyHandler, build_opener

ROOT = Path(__file__).resolve().parent.parent
REASONS = {
    'lidar': '未收到新鲜的激光雷达数据',
    'global_map': '全局障碍地图未就绪', 'local_map': '局部障碍地图未就绪',
    'localization': '定位未就绪', 'heading': '机头方向未就绪',
    'calibration': '安装参数未确认', 'motion_enabled': '导航运动开关未启用',
    'chassis': '底盘未达到 state=17、usage_mode=1 和导航步态',
    'sensor_extrinsics': '传感器安装参数未就绪',
    'service_active': '导航服务尚未激活', 'controller_stopped': '尚未确认底盘停止',
    'odometry': '室外定位的速度反馈未就绪', 'actions': '路径规划或跟踪服务未就绪',
    'exclusive_owners': '存在重复控制服务', 'command_guard': '运动指令保护服务未就绪',
    'planner_server': '路径规划服务未就绪', 'controller_server': '路径跟踪服务未就绪',
    'tf': '地图与机器人坐标关系未就绪',
    'map_coordinate_reference_mismatch': '地图尚未绑定到室外定位',
    'scene_execution_disabled': 'Scene 导航执行未启用',
    'waiting_for_stationary_imu_and_rtk': '等待 RTK 固定解和连续静止 5 秒',
    'initializing': '定位正在初始化',
    'rtk_fix_required': '等待 RTK 固定解',
}


def get_json(url):
    try:
        with build_opener(ProxyHandler({})).open(url, timeout=.4) as response:
            return json.load(response), None
    except (URLError, OSError, ValueError) as error:
        return {}, str(error)


def describe(scene, navigation, localization, errors):
    nav = scene.get('navigation') or navigation
    reasons = [REASONS.get(key, key) for key in nav.get('not_ready_reasons', [])]
    if not scene.get('is_active'):
        reasons.append((scene.get('binding') or {}).get('reason') or 'Scene 室外地图尚未加载完成')
    if scene.get('map_hold_reason'):
        reasons.append(scene['map_hold_reason'])
    fusion = localization.get('fusion') or nav.get('fusion') or {}
    if not localization.get('ready', fusion.get('navigation_ready', False)):
        for key in ('fault', 'capture_block_reason'):
            if localization.get(key):
                reasons.append(REASONS.get(localization[key], localization[key]))
        diagnostic = localization.get('diagnostic') or {}
        if diagnostic.get('estimator_reason'):
            reason = diagnostic['estimator_reason']
            reasons.append(REASONS.get(reason, reason))
        if fusion.get('rtk_grade') != 'fixed':
            reasons.append('RTK 尚未达到固定解（当前：%s）' % fusion.get('rtk_grade', '未知'))
        if not fusion.get('estimate_valid'):
            reasons.append('定位初始化静止采集 %.1f/5 秒' % (fusion.get('stationary_collected_s') or 0))
    reasons.extend(errors)
    ready = bool(scene.get('is_active') and scene.get('navigation', {}).get('ready'))
    return ready, list(dict.fromkeys(reasons))


def main():
    os.chdir(ROOT)
    port = int(os.environ['SCENE_WEB_PORT'])
    boot = subprocess.Popen(['rbnx', 'boot', '-f', 'robonix_manifest.yaml',
                             '--no-update-check', '-v'], start_new_session=True)
    stopping = False

    def stop(*_):
        nonlocal stopping
        stopping = True

    previous = {sig: signal.signal(sig, stop) for sig in (signal.SIGINT, signal.SIGTERM)}
    try:
        started = time.monotonic()
        report_at = started + 5
        last = None
        while boot.poll() is None and not stopping:
            if time.monotonic() >= report_at:
                scene, scene_error = get_json(f'http://127.0.0.1:{port}/api/outdoor/state')
                nav, nav_error = get_json('http://127.0.0.1:19985/api/status')
                loc, loc_error = get_json('http://127.0.0.1:19980/status')
                errors = [f'{name}暂未响应：{error}' for name, error in
                          (('Scene', scene_error), ('导航服务', nav_error), ('定位服务', loc_error)) if error]
                ready, reasons = describe(scene, nav, loc, errors)
                message = ('导航已就绪，地图：' + str(scene.get('binding', {}).get('map_id')) if ready else
                           '启动 %.0f 秒，暂不可导航：%s' % (time.monotonic()-started, '；'.join(reasons) or '等待服务就绪'))
                # 仅报告一次，不等待定位或导航就绪；之后保持原生 boot 运行。
                if not ready or last != message:
                    print(message, flush=True)
                last = message
                report_at = float("inf")
            time.sleep(.2)
        if not stopping:
            print('rbnx boot 已退出，退出码：%s' % boot.returncode, flush=True)
        return 0 if stopping else boot.returncode
    finally:
        if boot.poll() is None:
            os.killpg(boot.pid, signal.SIGINT)
            # Boot owns the teardown; give it the full shutdown budget before
            # any fallback. A second `rbnx shutdown` running at the same time
            # fights that teardown and leaves the state file unusable.
            try:
                boot.wait(timeout=60)
            except subprocess.TimeoutExpired:
                subprocess.run(['rbnx', 'shutdown', '-f', 'robonix_manifest.yaml'], timeout=60)
        for sig, handler in previous.items():
            signal.signal(sig, handler)


if __name__ == '__main__':
    raise SystemExit(main())
