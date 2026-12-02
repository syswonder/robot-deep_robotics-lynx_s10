# 山猫室外部署

本目录保存部署清单、现场参数和启动准备脚本。硬件代码在 `../primitives`，
定位、建图、导航和 Robonix 源码使用 outdoorNav 工作区根目录下的独立仓库。
完整操作见工作区 [室外导航快速启动](../../docs/OUTDOOR_QUICKSTART.md)。

在本地停止现有服务后，同步源码并在山猫增量编译：

```bash
bash tools/sync_robot.sh --scene-port 50120
```

脚本同时编译部署使用的 Robonix 工具和各服务，保留缓存，并清理旧
`outdoor/packages/`、`outdoor/framework/`。地图、标注、日志和私密配置保留。

在山猫的本目录执行：

```bash
bash scripts/start_navigation.sh
```

脚本加载环境并调用 `rbnx boot`，不控制底盘。
底盘模式、步态和站起操作由用户在网页“详细信息 → 底盘控制”中手动执行。

启动 5 秒后报告一次当前原因，不等待导航就绪。
Scene 默认加载最近保存的实采地图；IMU 缺失时后台重试，网页继续运行。
实际执行导航仍需满足定位条件。

停止优先在启动终端按 `Ctrl+C`：脚本把信号转给 `rbnx boot`，由它自己按清单收尾，
最多等 60 秒；超过后才调用一次 `rbnx shutdown`。**不要在 boot 还没退出时再从另一个终端跑
`rbnx shutdown`**——两条收尾并发的后果是 `shutdown refused ... stale/mismatched process groups`，
状态文件被保留，下一次启动要先成功停一次。

确需从另一终端停止时（启动终端已丢失），执行：

```bash
source scripts/environment.sh
rbnx shutdown -f robonix_manifest.yaml
```

`shutdown refused` 表示清单里有进程组对不上（PID 已被复用或进程已消失），robonix 故意不猜；
此时按 `Ctrl+C`/`SIGTERM` 结束 `scripts/start_navigation.py`，它会走同一条收尾流程。

当前仅使用 `robonix_manifest.yaml`，允许实际运动和步态切换。
Scene 端口读取 `run/scene.port`，首次默认 `50108`，由同步脚本的
`--scene-port` 参数修改。网页路径为 `/outdoor`，相机页面为 `/cam`。

室外程序在 ROS domain 80，本体通信在 domain 0。位置和速度来自室外定位，
不使用本体 `/ODOM`。默认使用激光雷达避障，步态区段来自已录制道路。
Nav2 参数见 `config/outdoor_nav2.yaml`，清单中的策略参数会覆盖对应默认值。
同事的室内直行配置保存在 [config/reference/](config/reference/README.md)，当前室外服务不加载。
地图和采集记录位于 `data/outdoor_mapping`，运行日志位于 `run`。

当前建图记录原始 RTK 天线坐标，导航使用 `estimator_mode: rtk` 直接读取同一位置，
不使用惯性位置融合、位置外推或 11cm 补偿。IMU 只提供航向和角速度，沿用已保存的航向校准；
`antenna_xy_m: [-0.11, 0.0]` 保留安装信息。地图与导航的位置参考点必须一致。

首次安装需要 ROS、drdds、雷达驱动、Nav2、Rust、uv 和本目录的 `.venv`。
GNSS 差分参数在 `config/gnss.base.yaml`，密码在权限为 600 的
`config/secrets.json`；安装参数和真实楼梯效果仍需现场核对。
