import sys, json, subprocess, re
from pathlib import Path

THEMES = {
    "1_mecha_grey": {
        "name": "Mecha Grey",
        "accent": "#708090",
        "accent_bright": "#a9b7c6",
        "bg": "#161a22"
    },
    "2_crimson_eclipse": {
        "name": "Crimson Eclipse",
        "accent": "#bf616a",
        "accent_bright": "#e06c75",
        "bg": "#1d1316"
    },
    "3_arctic_frost": {
        "name": "Arctic Frost",
        "accent": "#81a1c1",
        "accent_bright": "#88c0d0",
        "bg": "#151b24"
    },
    "4_sand_king": {
        "name": "Sand King",
        "accent": "#c88a4b",
        "accent_bright": "#ebcb8b",
        "bg": "#1e1812"
    },
    "5_emerald_woods": {
        "name": "Emerald Woods",
        "accent": "#3d8b68",
        "accent_bright": "#8fbcbb",
        "bg": "#121c18"
    }
}

def find_media(folder: Path, stem: str) -> str:
    for ext in ["gif", "webp", "png", "jpg", "jpeg"]:
        cand = folder / f"{stem}.{ext}"
        if cand.exists():
            return str(cand)
    return str(folder / f"{stem}.jpg")

tid = sys.argv[1] if len(sys.argv) > 1 else "1_mecha_grey"
if tid not in THEMES:
    tid = "1_mecha_grey"

t = THEMES[tid]
tdir = Path.home() / "Pictures/themes" / tid
wall = find_media(tdir, "wall")
backdrop = find_media(tdir, "backdrop")
avatar = find_media(tdir, "avatar")

state_file = Path.home() / ".config/quickshell/current_theme.json"
state_file.write_text(json.dumps({
    "id": tid,
    "name": t["name"],
    "accent": t["accent"],
    "accentBright": t["accent_bright"],
    "bg": t["bg"],
    "wall": wall,
    "backdrop": backdrop,
    "avatar": avatar
}, ensure_ascii=False, indent=2))

# Убираем резкий swaybg, так как обои теперь плавно меняет сам Quickshell
subprocess.run(["pkill", "-9", "swaybg"], stderr=subprocess.DEVNULL)

# Обновляем Waybar CSS
waybar_css = Path.home() / ".config/waybar/style.css"
if waybar_css.exists():
    css = waybar_css.read_text()
    css = re.sub(r"rgba\(112,\s*128,\s*144,\s*0\.35\)", t["accent"], css)
    css = re.sub(r"#a9b7c6|#e06c75|#88c0d0|#ebcb8b|#8fbcbb", t["accent_bright"], css)
    css = re.sub(r"#708090|#bf616a|#81a1c1|#c88a4b|#3d8b68", t["accent"], css)
    
    css = re.sub(r"#workspaces button\.active,\s*#workspaces button\.focused\s*\{[^}]*\}",
                 f"#workspaces button.active, #workspaces button.focused {{ background-color: {t['accent']}; border: 1px solid {t['accent_bright']}; color: #ffffff; }}",
                 css)

    waybar_css.write_text(css)
    subprocess.run(["pkill", "-SIGUSR2", "waybar"], stderr=subprocess.DEVNULL)

# Обновляем рамку Niri
niri_cfg = Path.home() / ".config/niri/config.kdl"
if niri_cfg.exists():
    nk = niri_cfg.read_text()
    accent_br = t["accent_bright"]
    nk = re.sub(r"active-color\s+\"#[0-9a-fA-F]{6}\"", f"active-color \"{accent_br}\"", nk)
    niri_cfg.write_text(nk)


# 6. Обновляем активный рабочий стол в Waybar (rgba фон и рамку)
if waybar_css.exists():
    css = waybar_css.read_text()
    hex_c = t["accent"].lstrip("#")
    r, g, b = int(hex_c[0:2], 16), int(hex_c[2:4], 16), int(hex_c[4:6], 16)
    css = re.sub(r"rgba\(\d+,\s*\d+,\s*\d+,\s*0\.35\)", f"rgba({r}, {g}, {b}, 0.45)", css)
    css = re.sub(r"rgba\(\d+,\s*\d+,\s*\d+,\s*0\.45\)", f"rgba({r}, {g}, {b}, 0.45)", css)
    
    css = re.sub(r"#workspaces button\.active,\s*#workspaces button\.focused\s*\{[^}]*\}",
                 f"#workspaces button.active, #workspaces button.focused {{ background-color: {t['accent']}; border: 1px solid {t['accent_bright']}; color: #ffffff; }}",
                 css)

    waybar_css.write_text(css)
    subprocess.run(["pkill", "-SIGUSR2", "waybar"], stderr=subprocess.DEVNULL)

# 7. Обновляем акцентные цвета в меню питания wlogout (~/.config/wlogout/style.css)
wlogout_css = Path.home() / ".config/wlogout/style.css"
if wlogout_css.exists():
    wc = wlogout_css.read_text()
    wc = re.sub(r"#[0-9a-fA-F]{6}", lambda m: t["accent_bright"] if m.group(0).lower() in ["#cba6f7", "#b4befe", "#89b4fa", "#a9b7c6", "#e06c75", "#88c0d0", "#ebcb8b", "#8fbcbb"] else m.group(0), wc)
    wc = re.sub(r"border-color:\s*#[0-9a-fA-F]{6};", f"border-color: {t['accent_bright']};", wc)
    wlogout_css.write_text(wc)


# 7. Красим wlogout (style.css и SVG-иконки) в цвета активной темы
wlogout_css = Path.home() / ".config/wlogout/style.css"
if wlogout_css.exists():
    wc = wlogout_css.read_text()
    hex_c = t["accent"].lstrip("#")
    r, g, b = int(hex_c[0:2], 16), int(hex_c[2:4], 16), int(hex_c[4:6], 16)
    wc = re.sub(r"border:\s*1px solid #[0-9a-fA-F]{6};", f"border: 1px solid {t['accent']};", wc)
    wc = re.sub(r"border:\s*2px solid #[0-9a-fA-F]{6};", f"border: 2px solid {t['accent_bright']};", wc)
    wc = re.sub(r"background-color:\s*rgba\(\d+,\s*\d+,\s*\d+,\s*0\.28\);", f"background-color: rgba({r}, {g}, {b}, 0.28);", wc)
    wlogout_css.write_text(wc)

wlogout_icons = Path.home() / ".config/wlogout/icons"
if wlogout_icons.exists():
    accent_br = t["accent_bright"]
    for svg in wlogout_icons.glob("*.svg"):
        st = svg.read_text()
        st = re.sub(r'fill="(?!none)[^"]+"', f'fill="{accent_br}"', st)
        st = re.sub(r'stroke="(?!none)[^"]+"', f'stroke="{accent_br}"', st)
        svg.write_text(st)

print(json.dumps({
    "id": tid,
    "name": t["name"],
    "accent": t["accent"],
    "accentBright": t["accent_bright"],
    "bg": t["bg"],
    "wall": wall,
    "backdrop": backdrop,
    "avatar": avatar
}, ensure_ascii=False))
