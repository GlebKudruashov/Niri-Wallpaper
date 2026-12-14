import urllib.request, json, datetime
try:
    r = urllib.request.urlopen("https://api.open-meteo.com/v1/forecast?latitude=55.7558&longitude=37.6173&current=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=Europe%2FMoscow", timeout=5)
    d = json.loads(r.read().decode())
    cur = d["current"]
    daily = d["daily"]
    days_ru = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
    forecast = []
    for i in range(7):
        dt = datetime.date.fromisoformat(daily["time"][i])
        wname = "Сегодня" if i == 0 else days_ru[dt.weekday()]
        forecast.append({
            "day": wname,
            "code": daily["weather_code"][i],
            "max": round(daily["temperature_2m_max"][i]),
            "min": round(daily["temperature_2m_min"][i])
        })
    out = {
        "temp": f"{round(cur['temperature_2m'])}°",
        "code": cur["weather_code"],
        "forecast": forecast
    }
    print(json.dumps(out, ensure_ascii=False))
except Exception:
    print(json.dumps({"temp": "--°", "code": 3, "forecast": []}))
