import urllib.request, json
try:
    r = urllib.request.urlopen("https://api.open-meteo.com/v1/forecast?latitude=55.7558&longitude=37.6173&current=temperature_2m,weather_code", timeout=5)
    c = json.loads(r.read().decode())["current"]
    print(f"{round(c['temperature_2m'])}°|{c['weather_code']}")
except Exception as e:
    print("--°|3")
