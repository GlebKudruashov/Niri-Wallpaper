import sys, json, subprocess, re
from pathlib import Path

THEMES = {
    "1_mecha_grey": {"name": "Mecha Grey", "accent": "#708090", "accent_bright": "#a9b7c6", "bg": "#161a22", "ff_key": "light_white", "ff_title": "white", "ff_sep": "bright_black"},
    "2_crimson_eclipse": {"name": "Crimson Eclipse", "accent": "#bf616a", "accent_bright": "#e06c75", "bg": "#150d10", "ff_key": "red", "ff_title": "light_red", "ff_sep": "red"},
    "3_arctic_frost": {"name": "Arctic Frost", "accent": "#81a1c1", "accent_bright": "#88c0d0", "bg": "#151b24", "ff_key": "cyan", "ff_title": "light_cyan", "ff_sep": "cyan"},
    "4_sand_king": {"name": "Sand King", "accent": "#c88a4b", "accent_bright": "#ebcb8b", "bg": "#1e1812", "ff_key": "yellow", "ff_title": "light_yellow", "ff_sep": "yellow"},
    "5_emerald_woods": {"name": "Emerald Woods", "accent": "#3d8b68", "accent_bright": "#8fbcbb", "bg": "#121c18", "ff_key": "green", "ff_title": "light_green", "ff_sep": "green"},
    "6_nitrous": {"name": "NITROUS", "accent": "#64748b", "accent_bright": "#0f172a", "bg": "#f4f6f9", "ff_key": "blue", "ff_title": "black", "ff_sep": "bright_black"}
}

def find_media(folder: Path, stem: str) -> str:
    for ext in ["gif", "webp", "png", "jpg", "jpeg"]:
        cand = folder / f"{stem}.{ext}"
        if cand.exists(): return str(cand)
    return str(folder / f"{stem}.jpg")

tid = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] in THEMES else "1_mecha_grey"
t = THEMES[tid]
tdir = Path.home() / "Pictures/themes" / tid
wall, backdrop, avatar = find_media(tdir, "wall"), find_media(tdir, "backdrop"), find_media(tdir, "avatar")

(Path.home() / ".config/quickshell/current_theme.json").write_text(json.dumps({
    "id": tid, "name": t["name"], "accent": t["accent"], "accentBright": t["accent_bright"],
    "bg": t["bg"], "wall": wall, "backdrop": backdrop, "avatar": avatar
}, ensure_ascii=False, indent=2))

hex_c = t["accent"].lstrip("#")
r, g, b = int(hex_c[0:2], 16), int(hex_c[2:4], 16), int(hex_c[4:6], 16)
acc, br, bg = t["accent"], t["accent_bright"], t["bg"]

waybar_css = Path.home() / ".config/waybar/style.css"
if waybar_css.exists():
    css = waybar_css.read_text()
    css = re.sub(r"rgba\(\d+,\s*\d+,\s*\d+,\s*0\.45\)", f"rgba({r}, {g}, {b}, 0.45)", css)
    css = re.sub(r"#a9b7c6|#e06c75|#88c0d0|#ebcb8b|#8fbcbb", br, css)
    css = re.sub(r"#708090|#bf616a|#81a1c1|#c88a4b|#3d8b68", acc, css)
    css = re.sub(r"#workspaces button\.active,\s*#workspaces button\.focused\s*\{[^}]*\}", f"#workspaces button.active, #workspaces button.focused {{ background-color: rgba({r}, {g}, {b}, 0.65); border: 1px solid {br}; color: #ffffff; }}", css)
    waybar_css.write_text(css)
    subprocess.run(["pkill", "-SIGUSR2", "waybar"], stderr=subprocess.DEVNULL)

niri_cfg = Path.home() / ".config/niri/config.kdl"
if niri_cfg.exists():
    niri_cfg.write_text(re.sub(r"active-color\s+\"#[0-9a-fA-F]{6}\"", f"active-color \"{br}\"", niri_cfg.read_text()))

wlogout_css = Path.home() / ".config/wlogout/style.css"
if wlogout_css.exists():
    wc = wlogout_css.read_text()
    wc = re.sub(r"border:\s*1px solid #[0-9a-fA-F]{6};", f"border: 1px solid {acc};", wc)
    wc = re.sub(r"border:\s*2px solid #[0-9a-fA-F]{6};", f"border: 2px solid {br};", wc)
    wc = re.sub(r"background-color:\s*rgba\(\d+,\s*\d+,\s*\d+,\s*0\.28\);", f"background-color: rgba({r}, {g}, {b}, 0.28);", wc)
    wlogout_css.write_text(wc)

wlogout_icons = Path.home() / ".config/wlogout/icons"
if wlogout_icons.exists():
    for svg in wlogout_icons.glob("*.svg"):
        st = svg.read_text()
        st = re.sub(r"fill=\"(?!none)[^\"]+\"", f"fill=\"{br}\"", st)
        st = re.sub(r"stroke=\"(?!none)[^\"]+\"", f"stroke=\"{br}\"", st)
        svg.write_text(st)

ala_cfg = Path.home() / ".config/alacritty/alacritty.toml"
if ala_cfg.exists():
    ac = ala_cfg.read_text()
    fg = "#1e293b" if tid == "6_nitrous" else ("#f4d6d9" if tid == "2_crimson_eclipse" else "#eceff4")
    ac = re.sub(r"(?m)^background\s*=\s*\"#[0-9a-fA-F]{6}\"", f"background = \"{bg}\"", ac)
    ac = re.sub(r"(?m)^foreground\s*=\s*\"#[0-9a-fA-F]{6}\"", f"foreground = \"{fg}\"", ac)
    ac = re.sub(r"(?m)^cursor\s*=\s*\"#[0-9a-fA-F]{6}\"", f"cursor = \"{br}\"", ac)
    if "[colors.selection]" not in ac:
        ac += f"\n[colors.selection]\ntext = \"#ffffff\"\nbackground = \"{acc}\"\n"
    else:
        ac = re.sub(r"(\[colors\.selection\][^\[]*background\s*=\s*\")#[0-9a-fA-F]{6}(\")", rf"\g<1>{acc}\g<2>", ac)
    ala_cfg.write_text(ac)

f_acc, f_br = acc.lstrip("#"), br.lstrip("#")
subprocess.run(["fish", "-c", f"set -U fish_color_command {f_br}; set -U fish_color_param {f_br}; set -U fish_color_cwd {f_br}; set -U fish_color_host {f_acc}; set -U fish_color_user {f_br}; set -U fish_color_autosuggestion {f_acc}"], stderr=subprocess.DEVNULL)

ff_cfg = Path.home() / ".config/fastfetch/config.jsonc"
if ff_cfg.exists():
    fc = ff_cfg.read_text()
    ff_txt = tdir / "fastfetch.txt"
    if tid != "1_mecha_grey" and ff_txt.exists():
        fc = re.sub(r"(\"type\"\s*:\s*\")[^\"]+(\")", r"\g<1>file-raw\g<2>", fc, count=1)
        fc = re.sub(r"(\"source\"\s*:\s*\")[^\"]+(\")", rf"\g<1>{ff_txt}\g<2>", fc, count=1)
    else:
        fc = re.sub(r"(\"type\"\s*:\s*\")[^\"]+(\")", r"\g<1>command-raw\g<2>", fc, count=1)
        fc = re.sub(r"(\"source\"\s*:\s*\")[^\"]+(\")", r"\g<1>/home/glebkudr/.cargo/bin/pokeget machamp --hide-name\g<2>", fc, count=1)
    fc = re.sub(r"(\"display\"\s*:\s*\{\s*\"separator\"\s*:\s*\")[^\"]+(\")", r"\g<1> ➔ \g<2>", fc, count=1)
    k_c, t_c, s_c = t["ff_key"], t["ff_title"], t["ff_sep"]
    c_obj = f"\"color\": {{\n      \"keys\": \"{k_c}\",\n      \"title\": \"{t_c}\",\n      \"output\": \"white\",\n      \"separator\": \"{s_c}\"\n    }}"
    fc = re.sub(r"\"color\"\s*:\s*\{[^}]+\}", c_obj, fc, count=1)
    ff_cfg.write_text(fc)
    subprocess.run(["pkill", "-USR1", "fish"], stderr=subprocess.DEVNULL)


# 7. Синхронизация ASCII Eye (~/.config/asciieye/theme.ini)
eye_cfg = {
    "1_mecha_grey":      (3, "#8896a6", "#a9b7c6", "#708090", "#050608", "#eceff4"),
    "2_crimson_eclipse": (0, "#bf616a", "#e06c75", "#9e3b44", "#080305", "#ffd6da"),
    "3_arctic_frost":    (2, "#81a1c1", "#88c0d0", "#5e81ac", "#04070d", "#e5f4fa"),
    "4_sand_king":       (6, "#c88a4b", "#ebcb8b", "#a36a32", "#0a0704", "#fff0d4"),
    "5_emerald_woods":   (1, "#3d8b68", "#8fbcbb", "#2b6e50", "#040a07", "#d8f5e8"),
    "6_nitrous":         (3, "#64748b", "#0f172a", "#94a3b8", "#f4f6f9", "#1e293b"),
}.get(tid, (3, "#8896a6", "#a9b7c6", "#708090", "#050608", "#eceff4"))

eye_dir = Path.home() / ".config/asciieye"
eye_dir.mkdir(parents=True, exist_ok=True)
ini_file = eye_dir / "theme.ini"
ini_lines = [
    f"ui.theme = {eye_cfg[0]}",
    "ui.visible = false",
    "ui.autosave = false",
    "env.mix = 1.0",
    "iris.mix = 1.0",
    "vein.amt = 1.0",
    f"env = {eye_cfg[1]}",
    f"iris = {eye_cfg[2]}",
    f"vein.col = {eye_cfg[3]}",
    f"bg = {eye_cfg[4]}",
    f"pat.col = {eye_cfg[2]}",
    f"seal.col = {eye_cfg[5]}",
]
ini_file.write_text(chr(10).join(ini_lines) + chr(10))

if subprocess.run(["pgrep", "-x", "asciieye"], stdout=subprocess.DEVNULL).returncode == 0:
    subprocess.run(["pkill", "-x", "asciieye"], stderr=subprocess.DEVNULL)
    subprocess.Popen(["env", f"ASCIIEYE_CONFIG={ini_file}", "/home/glebkudr/.cargo/bin/asciieye"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

# 8. Синхронизация темы Obsidian (cssTheme в appearance.json + CSS-сниппет fedora-dynamic-theme.css)
obs_theme_map = {
    "1_mecha_grey": "Atom",
    "2_crimson_eclipse": "ITS Theme",
    "3_arctic_frost": "Obsidian Nord",
    "4_sand_king": "ITS Theme",
    "5_emerald_woods": "Obsidian Nord",
}
obs_community = obs_theme_map.get(tid, "Atom")

if tid == "6_nitrous":
    obs_css = f"""body.theme-light, .theme-light {{
  --background-primary: #ffffff !important;
  --background-primary-alt: #f4f6f9 !important;
  --background-secondary: #eef2f6 !important;
  --background-secondary-alt: #e2e8f0 !important;
  --interactive-accent: #334155 !important;
  --interactive-accent-hover: #0f172a !important;
  --text-normal: #1e293b !important;
  --text-muted: #475569 !important;
  --text-accent: #0284c7 !important;
  --caret-color: #0f172a !important;
  --text-selection: rgba(148, 163, 184, 0.35) !important;
  --h1-color: #0f172a !important;
  --h2-color: #1e293b !important;
  --h3-color: #334155 !important;
}}
"""
else:
    obs_css = f"""body.theme-dark, .theme-dark {{
  --background-primary: {bg} !important;
  --background-primary-alt: {bg} !important;
  --background-secondary: {bg} !important;
  --background-secondary-alt: {bg} !important;
  --interactive-accent: {acc} !important;
  --interactive-accent-hover: {br} !important;
  --text-accent: {br} !important;
  --text-accent-hover: #ffffff !important;
  --caret-color: {br} !important;
  --text-selection: rgba({r}, {g}, {b}, 0.35) !important;
  --tab-text-color-focused-active: {br} !important;
  --tab-text-color-focused-active-current: #ffffff !important;
  --nav-item-color-active: {br} !important;
  --nav-item-background-active: rgba({r}, {g}, {b}, 0.22) !important;
  --h1-color: {br} !important;
  --h2-color: {br} !important;
  --h3-color: {acc} !important;
  --blockquote-border-color: {br} !important;
  --link-color: {br} !important;
  --link-external-color: {br} !important;
  --tag-color: {br} !important;
  --tag-background: rgba({r}, {g}, {b}, 0.20) !important;
}}
"""

for obs_dir in Path.home().rglob(".obsidian"):
    if obs_dir.is_dir() and ".local/share" not in str(obs_dir) and ".cache" not in str(obs_dir):
        snip_dir = obs_dir / "snippets"
        snip_dir.mkdir(parents=True, exist_ok=True)
        (snip_dir / "fedora-dynamic-theme.css").write_text(obs_css)
        app_json = obs_dir / "appearance.json"
        try:
            cfg = json.loads(app_json.read_text()) if app_json.exists() else {}
            cfg["theme"] = "moonstone" if tid == "6_nitrous" else "obsidian"
            cfg["cssTheme"] = obs_community
            cfg["accentColor"] = br
            snips = set(cfg.get("enabledCssSnippets", []))
            snips.add("fedora-dynamic-theme")
            cfg["enabledCssSnippets"] = list(snips)
            app_json.write_text(json.dumps(cfg, indent=2, ensure_ascii=False))
        except Exception:
            pass

print(json.dumps({"id": tid, "name": t["name"], "accent": acc, "accentBright": br, "bg": bg, "wall": wall, "backdrop": backdrop, "avatar": avatar}, ensure_ascii=False))
