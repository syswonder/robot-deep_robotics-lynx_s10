"""检查当前室外清单的依赖和配置，不连接硬件。"""

import copy
import os
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
WORKSPACE = ROOT.parents[1]


def entries():
    manifest = yaml.safe_load((ROOT / "robonix_manifest.yaml").read_text())
    return {item["name"]: item for section in ("primitive", "service")
            for item in manifest[section]}


def test_deployment_paths_resolve(monkeypatch):
    monkeypatch.setenv("OUTDOOR_DEPLOY_ROOT", str(ROOT))
    monkeypatch.setenv("OUTDOOR_PACKAGES_ROOT", str(WORKSPACE))
    monkeypatch.setenv("ROBONIX_SOURCE_PATH", str(WORKSPACE / "robonix"))
    for item in entries().values():
        folder = Path(os.path.expandvars(item["path"]))
        folder = folder if folder.is_absolute() else ROOT / folder
        assert folder.is_dir(), folder
        manifest = folder / item.get("manifest", "package_manifest.yaml")
        assert manifest.is_file(), manifest
    soma = yaml.safe_load((ROOT / "config/soma.yaml").read_text())
    assert (ROOT / "config" / soma["urdf"]["path"]).is_file()
    assert (ROOT / "scripts/prepare_chassis.py").is_file()
    assert (ROOT / "scripts/build_scene_bindings.sh").is_file()


def test_deployment_passes_service_validators():
    from localization_outdoor.configuration import validate as localization_config
    from outdoor_nav.configuration import validate as navigation_config
    from wit_imu.driver import parse_config as imu_config

    items = entries()
    localization_config(items["localization_outdoor"]["config"])
    imu_config(items["wit_imu"]["config"])
    nav = copy.deepcopy(items["outdoor_execution"]["config"])
    nav["params_file"] = str(ROOT / "config/outdoor_nav2.yaml")
    navigation_config(nav)
