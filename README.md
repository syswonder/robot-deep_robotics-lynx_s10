# 山猫室外导航部署

本仓库维护 RTK＋WIT IMU 室外导航的部署配置和山猫设备接口。

| 目录 | 用途 |
|---|---|
| [outdoor/](outdoor/README.md) | 启动清单、现场参数、启动脚本和核心检查 |
| `primitives/primitive-lynx_chassis` | 底盘速度、步态和状态反馈 |
| `primitives/primitive-lynx_lidar` | 雷达驱动与点云 |
| `primitives/primitive-lynx_camera` | 相机画面 |
| [tools/camera_view/](tools/camera_view/README.md) | 独立相机网页和电量显示 |
| `tools/navigation/prepare_navigation.py` | 手动准备导航模式，不发送速度 |
| [outdoor/config/reference/](outdoor/config/reference/README.md) | 同事的室内直行调参参考，当前不加载 |

操作步骤见 [室外导航快速启动](../docs/OUTDOOR_QUICKSTART.md)。
定位、地图、导航和框架源码位于工作区同级独立仓库。
室外使用 RTK＋WIT IMU，不使用本体 `/ODOM`。

旧室内整机清单、FAST-LIO、本体 IMU/健康原语、机械臂脚本、旧模型和备份已清理。
`山猫使用说明.md` 和 `S10软件开发指南202607.md` 保留为硬件与协议参考；
其中旧室内启动命令和路径不适用于当前部署。
地图、标注、日志、私密配置及现有构建产物保留。
