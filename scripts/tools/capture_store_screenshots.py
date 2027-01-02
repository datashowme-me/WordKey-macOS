#!/usr/bin/env python3
"""App Store 截图自动采集流水线（macOS + iPadOS）。

流程：用 seed_demo_state.py 写入演示数据 → 启动应用 → 截窗口/模拟器 → 合成规范尺寸 PNG。
输出：
  docs/appstore/screenshots/macos/*.png   2880×1800 RGB（Mac App Store 要求）
  docs/appstore/screenshots/ipad/*.png    2064×2752 RGB（iPad 13"，App Store 要求）

前置：
  * macOS 截图需要完整 Xcode（或已构建的 Release .app 路径用 --mac-app 指定）
  * iPad 截图需要 Xcode 模拟器 "iPad Pro 13-inch (M5)"，且已安装 Debug-iphonesimulator 构建

用法：
  python3 scripts/tools/capture_store_screenshots.py            # 两端全拍
  python3 scripts/tools/capture_store_screenshots.py --only macos
  python3 scripts/tools/capture_store_screenshots.py --only ipad
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SEED = ROOT / "scripts" / "seed_demo_state.py"
TOOLS = ROOT / "scripts" / "tools"
OUT_MAC = ROOT / "docs" / "appstore" / "screenshots" / "macos"
OUT_IPAD = ROOT / "docs" / "appstore" / "screenshots" / "ipad"

MAC_CANVAS = (2880, 1800)
DEVICE_NAME = "iPad Pro 13-inch (M5)"
BUNDLE_ID = "me.datashowme.fountype"

# 画面清单：name, 参数, 可选按键 (keyCode, [modifiers])
# 画面配方：name -> (seed 参数, 可选按键 (keyCode, [modifiers]))
SPECS = {
    "practice-focus": (dict(profile="focus", section="practice", theme="light", mode="copy",
                            deck="starter", index=0), None),
    "guided-learning": (dict(profile="guided", section="practice", theme="light", mode="copy",
                             deck="starter", index=1), None),
    "library-notebook": (dict(profile="focus", section="library", theme="light"), None),
    "article-extractor": (dict(profile="focus", section="extractor", theme="light"), None),
    "mastery-report": (dict(profile="focus", section="report", theme="light"), None),
    "a4-worksheet": (dict(profile="focus", section="practice", theme="light", mode="copy",
                          deck="starter", index=0), (35, ["cmd"])),           # ⌘P
    "command-palette": (dict(profile="focus", section="practice", theme="light", mode="copy",
                             deck="starter", index=0), (40, ["cmd"])),          # ⌘K
    "dark-focus": (dict(profile="focus", section="practice", theme="dark", mode="context",
                        deck="starter", index=2), None),
}

# 每端出图顺序（文件名按顺序编号）
MAC_ORDER = ["practice-focus", "library-notebook", "article-extractor", "mastery-report",
             "a4-worksheet", "command-palette", "dark-focus"]
# iPad 模拟器无法用键码打开展示型弹层，只保留主界面
IPAD_ORDER = ["practice-focus", "guided-learning", "library-notebook",
              "article-extractor", "mastery-report"]


def run(cmd, check=True, capture=False):
    res = subprocess.run(cmd, shell=isinstance(cmd, str), capture_output=capture, text=True)
    if check and res.returncode != 0:
        sys.stderr.write(f"[fail] {' '.join(cmd) if isinstance(cmd, list) else cmd}\n{res.stderr or ''}\n")
        raise SystemExit(1)
    return res


def ensure_tool(name: str) -> Path:
    bin_path = TOOLS / name
    src_path = TOOLS / f"{name}.swift"
    if not bin_path.exists() or src_path.stat().st_mtime > bin_path.stat().st_mtime:
        run(["swiftc", "-O", str(src_path), "-o", str(bin_path)])
    return bin_path


def seed(out_path: Path, params: dict):
    cmd = [sys.executable, str(SEED), "--out", str(out_path)]
    for k, v in params.items():
        cmd += [f"--{k}", str(v)]
    run(cmd)


def compose_mac(window_png: Path, out_png: Path, dark: bool):
    """把 2560×1640 的窗口截图居中合成到 2880×1800 画布（App Store 规范尺寸）。"""
    win = Image.open(window_png).convert("RGBA")
    canvas = Image.new("RGB", MAC_CANVAS, (18, 22, 26) if dark else (237, 233, 226))
    draw = ImageDraw.Draw(canvas)
    # 背景纵向渐变
    top, bottom = ((28, 34, 40), (12, 15, 18)) if dark else ((247, 244, 238), (226, 221, 211))
    for y in range(MAC_CANVAS[1]):
        t = y / MAC_CANVAS[1]
        draw.line([(0, y), (MAC_CANVAS[0], y)],
                  fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))

    x = (MAC_CANVAS[0] - win.width) // 2
    y = (MAC_CANVAS[1] - win.height) // 2
    alpha = win.split()[3]
    # 柔和投影
    shadow = Image.new("RGBA", MAC_CANVAS, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x + 6, y + 18, x + win.width - 6, y + win.height + 18], radius=24, fill=(0, 0, 0, 70))
    shadow = shadow.filter(ImageFilter.GaussianBlur(26))
    canvas = Image.alpha_composite(canvas.convert("RGBA"), shadow)
    canvas.paste(win, (x, y), alpha)
    canvas.convert("RGB").save(out_png, "PNG", optimize=True)


def capture_macos(mac_app: Path, only: list):
    winlist = ensure_tool("winlist")
    keyshot = ensure_tool("keyshot")
    state_dir = Path.home() / "Library" / "Application Support" / "Fountype"
    state_file = state_dir / "state.json"

    (state_dir).mkdir(parents=True, exist_ok=True)
    for idx, name in enumerate(MAC_ORDER, start=1):
        if only and name not in only:
            continue
        params, key = SPECS[name]
        run(["pkill", "-f", "Fountype.app/Contents/MacOS/Fountype"], check=False)
        time.sleep(1.0)
        seed(state_file, params)
        run(["open", "-a", str(mac_app)])
        time.sleep(6.5)
        pid = run(["pgrep", "-f", f"{mac_app}/Contents/MacOS/Fountype"], capture=True).stdout.strip().split("\n")[0]
        if key:
            code, mods = key
            run([str(keyshot), pid, str(code)] + mods)
            time.sleep(2.5)
        listing = run([str(winlist), "Fountype"], capture=True).stdout.strip().split("\n")
        # 取主窗口（或最新弹出的 sheet）：选面积最大的窗口
        best = None
        for line in listing:
            parts = line.split("\t")
            if len(parts) < 2:
                continue
            wid = parts[0]
            w, h = (int(v) for v in parts[1].split("x"))
            if best is None or w * h > best[1]:
                best = (wid, w * h)
        if not best:
            raise SystemExit("未找到 Fountype 窗口")
        tmp_png = Path(tempfile.mkdtemp()) / "raw.png"
        run(["screencapture", "-x", "-o", f"-l{best[0]}", str(tmp_png)])
        OUT_MAC.mkdir(parents=True, exist_ok=True)
        out_png = OUT_MAC / f"{idx:02d}-{name}.png"
        compose_mac(tmp_png, out_png, dark=(params.get("theme") == "dark"))
        print(f"[mac] {out_png.relative_to(ROOT)}")
    run(["pkill", "-f", "Fountype.app/Contents/MacOS/Fountype"], check=False)


def capture_ipad(only: list):
    xcrun = ["xcrun", "simctl"]
    env_note = "（需要 Xcode 工具链：export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer）"
    try:
        run(xcrun + ["boot", DEVICE_NAME])
    except SystemExit:
        print("启动模拟器失败" + env_note)
        raise
    time.sleep(18)
    run(xcrun + ["bootstatus", DEVICE_NAME, "-b"])
    # 状态条统一为 Apple 官方宣传的 9:41 满格
    run(xcrun + ["status_bar", DEVICE_NAME, "override", "--time", "9:41",
                 "--batteryState", "charged", "--batteryLevel", "100", "--wifiBars", "3"], check=False)
    container = run(xcrun + ["get_app_container", DEVICE_NAME, BUNDLE_ID, "data"], capture=True).stdout.strip()
    state_file = Path(container) / "Library" / "Application Support" / "Fountype" / "state.json"
    state_file.parent.mkdir(parents=True, exist_ok=True)

    for idx, name in enumerate(IPAD_ORDER, start=1):
        if only and name not in only:
            continue
        params, _ = SPECS[name]
        run(xcrun + ["terminate", DEVICE_NAME, BUNDLE_ID], check=False)
        time.sleep(1.0)
        seed(state_file, params)
        run(xcrun + ["launch", DEVICE_NAME, BUNDLE_ID])
        time.sleep(7.0)
        OUT_IPAD.mkdir(parents=True, exist_ok=True)
        out_png = OUT_IPAD / f"{idx:02d}-{name}.png"
        run(xcrun + ["io", DEVICE_NAME, "screenshot", "--type=png", str(out_png)])
        # 确保为 RGB 无透明通道
        im = Image.open(out_png).convert("RGB")
        im.save(out_png, "PNG", optimize=True)
        print(f"[ipad] {out_png.relative_to(ROOT)} {im.size}")
    run(xcrun + ["terminate", DEVICE_NAME, BUNDLE_ID], check=False)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="", help="只拍指定 shot 名称，逗号分隔")
    ap.add_argument("--platform", default="both", choices=["macos", "ipad", "both"])
    ap.add_argument("--mac-app", default="", help="macOS .app 路径（默认自动查找 DerivedData Release 构建）")
    args = ap.parse_args()
    only = [s for s in args.only.split(",") if s]

    if args.platform in ("both", "macos"):
        mac_app = Path(args.mac_app) if args.mac_app else find_mac_app()
        capture_macos(mac_app, only)
    if args.platform in ("both", "ipad"):
        capture_ipad(only)


def find_mac_app() -> Path:
    candidates = sorted((Path.home() / "Library/Developer/Xcode/DerivedData").glob(
        "Fountype-*/Build/Products/Release/Fountype.app"))
    for c in candidates:
        return c
    raise SystemExit("找不到 macOS Release 构建，请先构建或用 --mac-app 指定")


if __name__ == "__main__":
    main()
