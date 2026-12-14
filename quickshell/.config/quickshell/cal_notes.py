import sys, json, datetime, subprocess
from pathlib import Path

DB = Path.home() / ".config/quickshell/calendar_notes.json"
if not DB.exists():
    DB.write_text("{}", encoding="utf-8")

def load_and_clean():
    try:
        raw = json.loads(DB.read_text(encoding="utf-8"))
    except Exception:
        raw = {}
    today = datetime.date.today().isoformat()
    cleaned = {k: v for k, v in raw.items() if k >= today and str(v).strip() != ""}
    if cleaned != raw:
        save_db(cleaned)
    return cleaned

def save_db(data):
    DB.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")

cmd = sys.argv[1] if len(sys.argv) > 1 else "get_all"
data = load_and_clean()

if cmd == "get_all":
    print(json.dumps(data, ensure_ascii=False))
elif cmd == "set":
    date_key = sys.argv[2]
    text = sys.argv[3].strip()
    today = datetime.date.today().isoformat()
    if text and date_key >= today:
        data[date_key] = text
    else:
        data.pop(date_key, None)
    save_db(data)
    print(json.dumps(data, ensure_ascii=False))
elif cmd == "check_today":
    today = datetime.date.today().isoformat()
    if today in data and data[today].strip():
        subprocess.run(["notify-send", "📅 Напоминание на сегодня", data[today]])
