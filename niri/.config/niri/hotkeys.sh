#!/usr/bin/env bash
if pgrep -f "fuzzel --dmenu --prompt .*Хоткеи" >/dev/null; then
    pkill -f "fuzzel --dmenu --prompt .*Хоткеи"
    exit 0
fi
LIST="◈  Mod + Shift + W       — Карусель тем оформления (6 тем)
◈  Mod + A               — Тактический HUD / Дашборд
◈  Super + Alt + L       — Заблокировать экран
◈  Mod + X               — Меню питания (wlogout)
◈  Mod + F1              — Эта шпаргалка по горячим клавишам
◈  Mod + Shift + /       — Системная справка Niri
─────────────────────────────────────────────────────────────
🚀 Mod + T / Mod + Enter — Терминал Alacritty
🌐 Mod + Z               — Браузер Zen
📝 Mod + N               — Заметки Obsidian
📁 Mod + Y               — Файловый менеджер Thunar
🗄️  Mod + Shift + D       — Базы данных DBeaver
🔍 Mod + D               — Меню запуска программ (fuzzel)
👁️  Mod + E               — ASCII Eye (процедурный глаз)
🎨 Mod + Shift + C       — Пипетка цвета с экрана
─────────────────────────────────────────────────────────────
📸 Ctrl + Shift + S      — Скриншот выбранной области
📸 Print                 — Скриншот выбранной области
📸 Ctrl + Print          — Скриншот всего экрана
📸 Alt + Print           — Скриншот активного окна
─────────────────────────────────────────────────────────────
🪟 Mod + O               — Обзор рабочих столов (Overview)
❌ Mod + Q               — Закрыть активное окно
↔️  Mod + H / J / K / L   — Фокус по окнам (или стрелки)
📦 Mod + Ctrl + H/J/K/L  — Переместить окно / колонку
🔢 Mod + 1..9            — Переключиться на рабочий стол 1..9
📤 Mod + Shift + 1..9    — Перенести окно на рабочий стол 1..9
🔄 Mod + Tab             — Предыдущий рабочий стол
📐 Mod + R               — Переключить ширину колонки
⬛ Mod + F               — Развернуть колонку (Maximize)
🖥️  Mod + Shift + F       — Полный экран (Fullscreen)
🎈 Mod + V               — Плавающий / тайлинговый режим
📑 Mod + W               — Режим вкладок (Tabbed)
🚪 Ctrl + Alt + Delete   — Выйти из сессии Niri"

echo "$LIST" | fuzzel --dmenu --prompt "⌨ Хоткеи: " --width 66 --lines 18
