import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications

ShellRoot {
    id: root
    property bool locked: false
    property bool dashboardOpen: false
    property bool wifiOpen: false
    property bool audioOpen: false
    property bool batteryOpen: false
    property bool btOpen: false
    property bool worldClockOpen: false
    property bool themeWheelOpen: false
    Process {
        id: loadSavedThemeProc
        running: true
        command: ["python3", "-c", "import json; print(json.dumps(json.load(open('/home/glebkudr/.config/quickshell/current_theme.json'))))"]
        stdout: SplitParser {
            onRead: (data) => {
                try {
                    let obj = JSON.parse(data.trim())
                    root.themeBg = obj.bg ? ("#f4" + obj.bg.replace("#", "")) : "#f4161a22"
                    root.themeAccent = obj.accent
                    root.themeAccentBright = obj.accentBright
                    root.wallSrcA = "file://" + obj.wall
                    root.backSrcA = "file://" + obj.backdrop
                    root.themeAvatar = "file://" + obj.avatar
                    for (let i = 0; i < root.themesData.length; i++) {
                        if (root.themesData[i].id === obj.id) root.themeIndex = i
                    }
                } catch (e) {}
            }
        }
    }
    property int themeIndex: 0
    property bool isLightTheme: (themesData[themeIndex] && themesData[themeIndex].id === "6_nitrous") || themeBg.indexOf("f4f6f9") !== -1
    property string themeBg: "#f4161a22"
    property string themeAccent: "#708090"
    property string themeAccentBright: "#a9b7c6"
    property string themeWall: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/wall.jpg"
    property string themeBackdrop: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/backdrop.jpg"
    property string themeAvatar: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/avatar.jpg"
    property int themeReloadTick: 0
    property bool useLayerB: false
    property string wallSrcA: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/wall.jpg"
    property string wallSrcB: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/wall.jpg"
    property string backSrcA: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/backdrop.jpg"
    property string backSrcB: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/backdrop.jpg" 

    property var themesData: [
        { id: "1_mecha_grey", name: "Mecha Grey", sub: "Индустриальная сталь", accent: "#64748b", bright: "#94a3b8", wall: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/wall.jpg", avatar: "file:///home/glebkudr/Pictures/themes/1_mecha_grey/avatar.jpg" },
        { id: "2_crimson_eclipse", name: "Crimson Eclipse", sub: "Багровое затмение", accent: "#bf616a", bright: "#e06c75", wall: "file:///home/glebkudr/Pictures/themes/2_crimson_eclipse/wall.jpg", avatar: "file:///home/glebkudr/Pictures/themes/2_crimson_eclipse/avatar.gif" },
        { id: "3_arctic_frost", name: "Arctic Frost", sub: "Ледяной минимализм", accent: "#81a1c1", bright: "#88c0d0", wall: "file:///home/glebkudr/Pictures/themes/3_arctic_frost/wall.jpg", avatar: "file:///home/glebkudr/Pictures/themes/3_arctic_frost/avatar.jpg" },
        { id: "4_sand_king", name: "Sand King", sub: "Песчаная буря", accent: "#c88a4b", bright: "#ebcb8b", wall: "file:///home/glebkudr/Pictures/themes/4_sand_king/wall.jpg", avatar: "file:///home/glebkudr/Pictures/themes/4_sand_king/avatar.jpg" },
        { id: "5_emerald_woods", name: "Emerald Woods", sub: "Ночной хвойный лес", accent: "#3d8b68", bright: "#8fbcbb", wall: "file:///home/glebkudr/Pictures/themes/5_emerald_woods/wall.jpg", avatar: "file:///home/glebkudr/Pictures/themes/5_emerald_woods/avatar.jpg" },
        { id: "6_nitrous", name: "NITROUS", sub: "Белый минимализм", bg: "#ffffff", accent: "#cbd5e1", bright: "#ffffff", wall: "file:///home/glebkudr/Pictures/themes/6_nitrous/wall.jpg", avatar: "file:///home/glebkudr/Pictures/themes/6_nitrous/avatar.jpg" }
    ]

    Process {
        id: applyThemeProc
        property var cmdArgs: ["echo"]
        command: cmdArgs
        stdout: SplitParser {
            onRead: (data) => {
                try {
                    let obj = JSON.parse(data.trim())
                    root.themeBg = obj.bg ? ("#f4" + obj.bg.replace("#", "")) : "#f4161a22"
                    root.themeAccent = obj.accent
                    root.themeAccentBright = obj.accentBright
                    root.themeReloadTick += 1
                    let nextWall = "file://" + obj.wall
                    let nextBack = "file://" + obj.backdrop
                    root.themeAvatar = "file://" + obj.avatar
                    if (!root.useLayerB) {
                        root.wallSrcB = nextWall
                        root.backSrcB = nextBack
                        root.useLayerB = true
                    } else {
                        root.wallSrcA = nextWall
                        root.backSrcA = nextBack
                        root.useLayerB = false
                    }
                    root.themeWall = nextWall
                    root.themeBackdrop = nextBack
                } catch (e) {}
            }
        }
    }
    property string pendingThemeId: ""
    Timer {
        id: themeApplyDebounce
        interval: 120
        repeat: false
        onTriggered: {
            applyThemeProc.cmdArgs = ["python3", "/home/glebkudr/.config/quickshell/apply_theme.py", root.pendingThemeId]
            applyThemeProc.running = true
        }
    }

    function selectThemeByIndex(idx) {
        let count = root.themesData.length
        root.themeIndex = ((idx % count) + count) % count
        let item = root.themesData[root.themeIndex]
        root.themeBg = item.bg ? ("#f4" + item.bg.replace("#", "")) : "#f4161a22"
        root.themeAccent = item.accent
        root.themeAccentBright = item.bright
        root.themeAvatar = item.avatar

        let nextBack = item.wall.replace(/\/wall\.[a-zA-Z0-9]+$/, "/backdrop.jpg")
        if (!root.useLayerB) {
            root.wallSrcB = item.wall
            root.backSrcB = nextBack
            root.useLayerB = true
        } else {
            root.wallSrcA = item.wall
            root.backSrcA = nextBack
            root.useLayerB = false
        }

        root.pendingThemeId = item.id
        themeApplyDebounce.restart()
    }
    property double lastWcToggleMs: 0
    property var worldCities: []

    function updateWorldClocks() {
        let zones = [
            { name: "Москва", country: "Россия", offset: 3 },
            { name: "Астана", country: "Казахстан", offset: 5 },
            { name: "Турин", country: "Италия", offset: 1 },
            { name: "Вашингтон", country: "США", offset: -5 },
            { name: "Париж", country: "Франция", offset: 1 }
        ]
        let now = new Date()
        let utcMs = now.getTime() + (now.getTimezoneOffset() * 60000)
        let res = []
        for (let i = 0; i < zones.length; i++) {
            let d = new Date(utcMs + zones[i].offset * 3600000)
            let h = d.getHours()
            let m = d.getMinutes()
            let s = d.getSeconds()
            let hh = (h < 10 ? "0" : "") + h
            let mm = (m < 10 ? "0" : "") + m
            res.push({
                city: zones[i].name,
                country: zones[i].country,
                timeStr: hh + ":" + mm,
                hAngle: ((h % 12) + m / 60.0) * 30.0,
                mAngle: (m + s / 60.0) * 6.0,
                sAngle: s * 6.0
            })
        }
        root.worldCities = res
    }

    Timer {
        interval: 1000
        running: root.worldClockOpen
        repeat: true
        onTriggered: root.updateWorldClocks()
    }
    property bool btPowered: true
    property bool btBusy: false
    property string btStatus: ""
    ListModel { id: btList }

    Process {
        id: btScanProc
        command: ["/home/glebkudr/.config/quickshell/bt_scan.sh"]
        onExited: root.btBusy = false
        stdout: SplitParser {
            onRead: (data) => {
                let parts = data.trim().split("|")
                if (parts[0] === "POWER") {
                    root.btPowered = (parts[1] === "1")
                    if (!root.btPowered) root.btStatus = "Адаптер выключен"
                } else if (parts[0] === "DEV" && parts.length >= 5) {
                    btList.append({
                        mac: parts[1],
                        devName: parts[2],
                        connected: parts[3] === "1",
                        paired: parts[4] === "1",
                        bat: (parts.length >= 6) ? parts[5] : "",
                        iconChar: (parts.length >= 7 && parts[6] !== "") ? parts[6] : "📶"
                    })
                }
            }
        }
    }

    Process {
        id: btActionProc
        property var cmdArgs: ["echo"]
        command: cmdArgs
        onExited: (code) => {
            root.btBusy = false
            root.btStatus = (code === 0) ? "✓ Готово" : "✕ Не удалось"
            btList.clear()
            btScanProc.running = true
        }
    }
    property bool anyPopoverOpen: root.wifiOpen || root.audioOpen || root.batteryOpen || root.calendarOpen || root.btOpen || root.worldClockOpen

    Timer {
        id: popoverAutoCloseTimer
        interval: 15000
        running: root.anyPopoverOpen
        repeat: false
        onTriggered: {
            root.wifiOpen = false
            root.audioOpen = false
            root.batteryOpen = false
            root.calendarOpen = false
            root.btOpen = false
            root.selectedDateKey = ""
        }
    }

    function resetPopoverTimer() {
        if (root.anyPopoverOpen) { popoverAutoCloseTimer.stop(); popoverAutoCloseTimer.start() }
    }
    property bool calendarOpen: false
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth()
    property var calDays: []
    property string calHeaderTitle: ""
    property var calNotes: ({})
    property string selectedDateKey: ""
    property string selectedDateLabel: ""
    property string noteDraftText: ""

    Process {
        id: loadNotesProc
        command: ["python3", "/home/glebkudr/.config/quickshell/cal_notes.py", "get_all"]
        stdout: SplitParser {
            onRead: (data) => {
                try {
                    root.calNotes = JSON.parse(data.trim())
                    root.buildCalendar(); loadNotesProc.running = true
                } catch (e) {}
            }
        }
    }

    Process {
        id: saveNoteProc
        property var cmdArgs: ["echo"]
        command: cmdArgs
        stdout: SplitParser {
            onRead: (data) => {
                try {
                    root.calNotes = JSON.parse(data.trim())
                    root.buildCalendar()
                } catch (e) {}
            }
        }
    }

    Process {
        id: checkTodayNoteProc
        command: ["python3", "/home/glebkudr/.config/quickshell/cal_notes.py", "check_today"]
    }

    // Проверяем заметки на сегодня при запуске (через 2 сек) и каждые 15 минут
    Timer { interval: 2000; running: true; repeat: false; onTriggered: checkTodayNoteProc.running = true }
    Timer { interval: 900000; running: true; repeat: true; onTriggered: checkTodayNoteProc.running = true }

    function buildCalendar() {
        let monthsRu = ["ЯНВАРЬ", "ФЕВРАЛЬ", "МАРТ", "АПРЕЛЬ", "МАЙ", "ИЮНЬ", "ИЮЛЬ", "АВГУСТ", "СЕНТЯБРЬ", "ОКТЯБРЬ", "НОЯБРЬ", "ДЕКАБРЬ"]
        root.calHeaderTitle = monthsRu[root.calMonth] + " " + root.calYear

        let firstDay = new Date(root.calYear, root.calMonth, 1).getDay()
        let startOffset = (firstDay === 0) ? 6 : (firstDay - 1) // Пн = 0 ... Вс = 6
        let daysInMonth = new Date(root.calYear, root.calMonth + 1, 0).getDate()

        let now = new Date()
        let isCurMonth = (now.getFullYear() === root.calYear && now.getMonth() === root.calMonth)
        let todayDate = now.getDate()

        let arr = []
        let mStr = (root.calMonth + 1 < 10 ? "0" : "") + (root.calMonth + 1)
        for (let i = 0; i < startOffset; i++) arr.push({ day: "", dateKey: "", hasNote: false, isToday: false, isWeekend: false })
        for (let d = 1; d <= daysInMonth; d++) {
            let col = (startOffset + d - 1) % 7
            let dStr = (d < 10 ? "0" : "") + d
            let dKey = root.calYear + "-" + mStr + "-" + dStr
            let hasN = root.calNotes && root.calNotes[dKey] !== undefined && root.calNotes[dKey] !== ""
            arr.push({ day: d.toString(), dateKey: dKey, hasNote: hasN, isToday: (isCurMonth && d === todayDate), isWeekend: (col >= 5) })
        }
        while (arr.length % 7 !== 0) arr.push({ day: "", dateKey: "", hasNote: false, isToday: false, isWeekend: false })
        root.calDays = arr
    }
    property bool langOsdOpen: false
    property string currentLayoutName: "US"
    property string currentLayoutFull: "ENGLISH"

    Timer {
        id: langOsdTimer
        interval: 1200
        onTriggered: root.langOsdOpen = false
    }

    // Следим за изменением раскладки Niri через поток событий niri msg event-stream
    Process {
        id: niriLangWatcher
        running: true
        command: ["sh", "-c", "niri msg -j event-stream | grep --line-buffered KeyboardLayoutSwitched"]
        stdout: SplitParser {
            onRead: (data) => {
                try {
                    let ev = JSON.parse(data.trim())
                    if (ev.KeyboardLayoutSwitched !== undefined) {
                        let idx = ev.KeyboardLayoutSwitched.idx
                        root.currentLayoutName = (idx === 0) ? "US" : "RU"
                        root.currentLayoutFull = (idx === 0) ? "ENGLISH" : "РУССКАЯ"
                        root.langOsdOpen = true
                        langOsdTimer.restart()
                    }
                } catch (e) {}
            }
        }
    }
    property int batPercent: 39
    property string batStatus: "От батареи"
    property string batTimeLeft: "Расчёт..."
    property string batPower: ""

    Process {
        id: batInfoProc
        command: ["/home/glebkudr/.config/quickshell/bat_info.sh"]
        stdout: SplitParser {
            onRead: (data) => {
                let parts = data.trim().split("|")
                if (parts.length >= 2) {
                    root.batPercent = parseInt(parts[0]) || 0
                    let st = parts[1]
                    root.batStatus = (st === "charging") ? "Заряжается" : ((st === "fully-charged") ? "Заряжен" : "От батареи")
                    let tm = parts[2] ? parts[2].replace("hours", "ч").replace("hour", "ч").replace("minutes", "мин").replace("minute", "мин") : "Неизвестно"
                    root.batTimeLeft = tm
                    root.batPower = parts[3] ? parts[3].replace("W", " Вт") : ""
                }
            }
        }
    }
    property string wifiTargetSsid: ""
    property string wifiPassInput: ""
    property string wifiStatus: ""
    property bool wifiConnecting: false
    property int volumeLevel: 70
    property bool audioMuted: false
    ListModel { id: wifiList }

    Process {
        id: wifiScanProc
        command: ["/home/glebkudr/.config/quickshell/wifi_scan.sh"]
stdout: SplitParser {
onRead: (data) => {
let parts = data.trim().split("|")
if (parts.length >= 4) {
wifiList.append({
inUse: parts[0] === "*",
ssid: parts[1],
signal: parseInt(parts[2]) || 0,
secure: parts[3] !== "" && parts[3] !== "--"
})
}
}
}
}

Process {
id: wifiConnectProc
property var cmdArgs: ["echo"]
command: cmdArgs
onExited: (code) => {
root.wifiStatus = (code === 0) ? "Подключено!" : "Ошибка подключения"
if (code === 0) {
root.wifiTargetSsid = ""
root.wifiPassInput = ""
wifiList.clear()
wifiScanProc.running = true
}
}
}

Process {
id: audioGetProc
command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@"]
stdout: SplitParser {
onRead: (data) => {
let s = data.trim()
root.audioMuted = s.includes("MUTED")
let m = s.match(/([0-9]+\.[0-9]+)/)
if (m) root.volumeLevel = Math.round(parseFloat(m[1]) * 100)
}
}
}
    property bool unlocking: false
    property bool authError: false
    property string passwordText: ""
    property int keyPulse: 0
    property string statusText: "СИСТЕМА ЗАБЛОКИРОВАНА"
    property bool authenticating: false

    // Интерактивные режимы карточек
    property bool weatherExpanded: false
    property bool playerExpanded: false

    property int cpuUsage: 0
    property string ramUsage: "0.0G"
    property string cpuTemp: "45°"
    property string weatherTemp: "--°"
    property string weatherDesc: "Москва"
    property string weatherIcon: "☁"
    property var weatherForecast: []

    function codeToIcon(code) {
        if (code === 0) return "☀"
        if (code <= 3) return "⛅"
        if (code === 45 || code === 48) return "🌫"
        if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return "🌧"
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "❄"
        if (code >= 95) return "⛈"
        return "☁"
    }

    function codeToDesc(code) {
        if (code === 0) return "Ясно"
        if (code <= 3) return "Облачно"
        if (code === 45 || code === 48) return "Туман"
        if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return "Дождь"
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "Снег"
        if (code >= 95) return "Гроза"
        return "Пасмурно"
    }

    function formatSec(s) {
        if (!s || s < 0) return "00:00"
        let m = Math.floor(s / 60)
        let sec = Math.floor(s % 60)
        return (m < 10 ? "0" + m : m) + ":" + (sec < 10 ? "0" + sec : sec)
    }

    // Сервер системных уведомлений (заменяет mako/dunst)
    ListModel { id: notifHistory }
    ListModel { id: activePopups }

    NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        actionsSupported: false

        onNotification: (notif) => {
            notif.tracked = true
            let item = {
                appName: notif.appName || "Система",
                summary: notif.summary || "Уведомление",
                body: notif.body || "",
                timeStr: Qt.formatTime(new Date(), "HH:mm")
            }
            notifHistory.insert(0, item)
            if (notifHistory.count > 10) notifHistory.remove(10)

            activePopups.insert(0, item)
            if (activePopups.count > 3) activePopups.remove(3)
            popupHideTimer.restart()
        }
    }

    Timer {
        id: popupHideTimer
        interval: 5000
        repeat: true
        running: activePopups.count > 0
        onTriggered: {
            if (activePopups.count > 0) activePopups.remove(activePopups.count - 1)
        }
    }

    Timer {
        id: unlockAnimTimer
        interval: 420
        onTriggered: { root.locked = false; root.unlocking = false }
    }

        IpcHandler {
        target: "shell"
        function toggleThemeWheel() {
            if (!root.locked) {
                root.dashboardOpen = false; root.wifiOpen = false; root.audioOpen = false; root.batteryOpen = false; root.calendarOpen = false; root.btOpen = false; root.worldClockOpen = false
                root.themeWheelOpen = !root.themeWheelOpen
            }
        }
        function toggleWorldClock() {
            let nowMs = Date.now()
            if (nowMs - root.lastWcToggleMs < 350) return
            root.lastWcToggleMs = nowMs

            if (!root.locked) {
                root.dashboardOpen = false; root.wifiOpen = false; root.audioOpen = false; root.batteryOpen = false; root.calendarOpen = false; root.btOpen = false
                root.worldClockOpen = !root.worldClockOpen
                if (root.worldClockOpen) root.updateWorldClocks()
            }
        }
        function toggleBluetooth() {
            if (!root.locked) {
                root.dashboardOpen = false; root.wifiOpen = false; root.audioOpen = false; root.batteryOpen = false; root.calendarOpen = false
                root.btOpen = !root.btOpen
                if (root.btOpen) {
                    root.btBusy = true; root.btStatus = "Поиск устройств..."
                    btList.clear(); btScanProc.running = true
                }
            }
        }
        function toggleCalendar() {
            if (!root.locked) {
                root.dashboardOpen = false; root.wifiOpen = false; root.audioOpen = false; root.batteryOpen = false; root.btOpen = false; root.worldClockOpen = false
                root.calendarOpen = !root.calendarOpen
                if (root.calendarOpen) {
                    let n = new Date()
                    root.calYear = n.getFullYear(); root.calMonth = n.getMonth()
                    root.buildCalendar()
                }
            }
        }
        function lock() {
            root.dashboardOpen = false; root.wifiOpen = false; root.audioOpen = false; root.calendarOpen = false; root.batteryOpen = false; root.calendarOpen = false; root.calendarOpen = false
            root.passwordText = ""; root.authError = false; root.unlocking = false
            root.statusText = "СИСТЕМА ЗАБЛОКИРОВАНА"; root.locked = true
        }
        function toggleDashboard() {
            if (!root.locked) {
                root.wifiOpen = false; root.audioOpen = false; root.batteryOpen = false; root.calendarOpen = false
                root.dashboardOpen = !root.dashboardOpen
            }
        }
        function toggleWifi() {
            if (!root.locked) {
                root.dashboardOpen = false; root.audioOpen = false; root.batteryOpen = false; root.calendarOpen = false; root.btOpen = false; root.worldClockOpen = false
                root.wifiOpen = !root.wifiOpen
                if (root.wifiOpen) {
                    root.wifiTargetSsid = ""; root.wifiStatus = "Поиск сетей..."
                    wifiList.clear(); wifiScanProc.running = true
                }
            }
        }
        function toggleAudio() {
            if (!root.locked) {
                root.dashboardOpen = false; root.wifiOpen = false; root.batteryOpen = false; root.calendarOpen = false; root.btOpen = false; root.worldClockOpen = false
                root.audioOpen = !root.audioOpen
                if (root.audioOpen) audioGetProc.running = true
            }
        }
        function toggleBattery() {
            if (!root.locked) {
                root.dashboardOpen = false; root.wifiOpen = false; root.audioOpen = false; root.calendarOpen = false; root.btOpen = false; root.worldClockOpen = false
                root.batteryOpen = !root.batteryOpen
                if (root.batteryOpen) batInfoProc.running = true
            }
        }
    }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: { if (responseRequired) respond(root.passwordText) }
        onCompleted: (result) => {
            root.authenticating = false
            if (result === PamResult.Success) {
                root.statusText = "ДОСТУП РАЗРЕШЁН"; root.authError = false
                root.unlocking = true; root.passwordText = ""; unlockAnimTimer.start()
            } else {
                root.statusText = "ОТКАЗАНО В ДОСТУПЕ"; root.authError = true; root.passwordText = ""
            }
        }
    }

    Process {
        id: sysMon
        command: ["sh", "-c", "awk '/cpu /{u=$2+$4; t=$2+$4+$5; print int(u*100/t)}' /proc/stat; free -h | awk '/Mem:/{print $3}'; sensors 2>/dev/null | awk '/Tctl:|Package id 0:/{print $2; exit}' | tr -d '+'"]
        stdout: SplitParser {
            property int lineIdx: 0
            onRead: (data) => {
                let val = data.trim()
                if (lineIdx === 0) root.cpuUsage = parseInt(val) || 0
                else if (lineIdx === 1) root.ramUsage = val
                else if (lineIdx === 2 && val !== "") root.cpuTemp = val
                lineIdx = (lineIdx + 1) % 3
            }
        }
    }

    Process {
        id: weatherProc
        command: ["python3", "/home/glebkudr/.config/quickshell/weather.py"]
        stdout: SplitParser {
            onRead: (data) => {
                try {
                    let obj = JSON.parse(data.trim())
                    root.weatherTemp = obj.temp
                    root.weatherIcon = root.codeToIcon(obj.code)
                    root.weatherDesc = root.codeToDesc(obj.code)
                    root.weatherForecast = obj.forecast || []
                } catch (e) {}
            }
        }
    }

    Timer { interval: 3000; running: root.locked || root.dashboardOpen; repeat: true; triggeredOnStart: true; onTriggered: sysMon.running = true }
    Timer { interval: 1800000; running: true; repeat: true; triggeredOnStart: true; onTriggered: weatherProc.running = true }

        // Компонент сверхплавной бегущей строки для длинных названий треков
    component MarqueeText: Item {
        id: mq
        property string text: ""
        property color color: "#eceff4"
        property int fontSize: 13
        property bool bold: true
        property bool centerWhenShort: false
        height: mqText.implicitHeight
        clip: true

        property bool needsScroll: mqText.implicitWidth > mq.width && mq.width > 0

        Text {
            id: mqText
            text: mq.text
            color: mq.color
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: mq.fontSize
            font.bold: mq.bold
            x: mq.needsScroll ? 0 : (mq.centerWhenShort ? Math.max(0, (mq.width - implicitWidth) / 2) : 0)

            SequentialAnimation on x {
                running: mq.needsScroll && mq.visible
                loops: Animation.Infinite
                PauseAnimation { duration: 1800 }
                NumberAnimation {
                    to: -(mqText.implicitWidth - mq.width + 6)
                    duration: Math.max(2600, (mqText.implicitWidth - mq.width) * 58)
                    easing.type: Easing.InOutQuad
                }
                PauseAnimation { duration: 1600 }
                NumberAnimation {
                    to: 0
                    duration: Math.max(2600, (mqText.implicitWidth - mq.width) * 58)
                    easing.type: Easing.InOutQuad
                }
            }
        }
    }

    // Общий интерактивный компонент HUD (используется и на экране блокировки, и в Дашборде Mod+A)
    component TacticalHudGrid: RowLayout {
        id: hudGrid
        property bool isLockMode: true
        spacing: 20

        // 1. ЛЕВЫЙ БЛОК: Погода (клик -> прогноз на 7 дней) + Графики CPU/RAM/TEMP
        Rectangle {
            Layout.preferredWidth: 280
            Layout.preferredHeight: 340
            radius: 20
            color: "#dd161a22"
            border.color: root.weatherExpanded ? "#a9b7c6" : "#44708090"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // Кликабельная шапка погоды
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: 12
                    color: weatherMouse.containsMouse ? "#252b37" : "transparent"

                    MouseArea {
                        id: weatherMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.weatherExpanded = !root.weatherExpanded
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        spacing: 10
                        Text { text: root.weatherIcon; color: "#eceff4"; font.pixelSize: 34 }
                        Column {
                            Layout.fillWidth: true
                            spacing: 2
                            RowLayout {
                                spacing: 8
                                Text { text: root.weatherTemp; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 24; font.bold: true }
                                Text { text: "Москва"; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 13 }
                            }
                            Text {
                                text: root.weatherExpanded ? "Нажмите для графиков ▴" : (root.weatherDesc + " • 7 дней ▾")
                                color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                            }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: "#33708090" }

                // Режим A: Прогноз на 7 дней вперёд (с шелковистым появлением)
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 4
                    opacity: root.weatherExpanded ? 1.0 : 0.0
                    visible: opacity > 0.01
                    scale: root.weatherExpanded ? 1.0 : 0.94
                    Behavior on opacity { NumberAnimation { duration: 480; easing.type: Easing.InOutCubic } }
                    Behavior on scale { NumberAnimation { duration: 560; easing.type: Easing.InOutCubic } }

                    Repeater {
                        model: root.weatherForecast
                        RowLayout {
                            Layout.fillWidth: true
                            Text { Layout.preferredWidth: 72; text: modelData.day; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: index === 0 }
                            Text { Layout.preferredWidth: 28; text: root.codeToIcon(modelData.code); color: "#eceff4"; font.pixelSize: 15 }
                            Item { Layout.fillWidth: true }
                            Text { text: modelData.max + "°"; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: true }
                            Text { text: "/ " + modelData.min + "°"; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                        }
                    }
                }

                // Режим B: Столбцы CPU / RAM / TEMP (с шелковистым появлением)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12
                    opacity: root.weatherExpanded ? 0.0 : 1.0
                    visible: opacity > 0.01
                    scale: root.weatherExpanded ? 0.94 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 480; easing.type: Easing.InOutCubic } }
                    Behavior on scale { NumberAnimation { duration: 560; easing.type: Easing.InOutCubic } }

                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 12; color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(24, parent.height * (root.cpuUsage / 100.0)); radius: 12; color: root.themeAccent }
                        Text { anchors.top: parent.top; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: "CPU"; color: root.themeAccentBright; font.pixelSize: 10; font.bold: true }
                        Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: root.cpuUsage + "%"; color: "#ffffff"; font.pixelSize: 12; font.bold: true }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 12; color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.height * 0.45; radius: 12; color: root.themeAccentBright }
                        Text { anchors.top: parent.top; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: "RAM"; color: root.themeAccentBright; font.pixelSize: 10; font.bold: true }
                        Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: root.ramUsage; color: "#ffffff"; font.pixelSize: 12; font.bold: true }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 12; color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.height * 0.55; radius: 12; color: root.themeAccentBright }
                        Text { anchors.top: parent.top; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: "TEMP"; color: root.themeAccentBright; font.pixelSize: 10; font.bold: true }
                        Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: root.cpuTemp; color: "#14171d"; font.pixelSize: 12; font.bold: true }
                    }
                }
            }
        }

        // 2. ЦЕНТРАЛЬНЫЙ БЛОК: Аватар Бэтмена + Пароль (в режиме блокировки) или Быстрый статус (в Дашборде)
        Rectangle {
            Layout.preferredWidth: 340
            Layout.preferredHeight: 340
            radius: 20
            color: "#ee161a22"
            border.color: root.unlocking ? "#a9b7c6" : "#66708090"
            border.width: 1

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 14

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    width: 140; height: 140

                    Rectangle {
                        anchors.centerIn: parent; width: 128; height: 128; radius: 64
                        color: "transparent"; border.color: root.themeAccentBright; border.width: 3
                        scale: root.unlocking ? 1.45 : 1.0
                        opacity: root.unlocking ? 0.0 : (root.authenticating ? 0.7 : 0.0)
                        Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutExpo } }
                        Behavior on opacity { NumberAnimation { duration: 350 } }
                    }

                    ClippingRectangle {
                        anchors.centerIn: parent; width: 128; height: 128; radius: 64
                        color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                        border.color: root.unlocking ? "#ffffff" : (root.authError ? "#bf616a" : "#708090")
                        border.width: root.unlocking ? 3 : 2
                        Image { anchors.fill: parent; source: root.themeAvatar; fillMode: Image.PreserveAspectCrop; visible: !root.themeAvatar.endsWith(".gif") } AnimatedImage { anchors.fill: parent; source: root.themeAvatar; fillMode: Image.PreserveAspectCrop; playing: true; paused: false; visible: root.themeAvatar.endsWith(".gif") }
                    }
                }

                Column {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "glebkudr@Honorbook"; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; font.bold: true }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: hudGrid.isLockMode ? root.statusText : "ТАКТИЧЕСКИЙ HUD // АКТИВЕН"
                        color: root.authError ? "#ff5555" : root.themeAccentBright
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true
                    }
                }

                Rectangle {
                    id: passBox
                    visible: hudGrid.isLockMode
                    Layout.alignment: Qt.AlignHCenter
                    width: 268; height: 46; radius: 13
                    color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                    clip: true
                    border.color: root.authError ? "#bf616a" : (root.unlocking ? "#ffffff" : (passPulseTimer.running ? "#eceff4" : (passInput.activeFocus ? "#8892b0" : "#44708090")))
                    border.width: passPulseTimer.running || root.unlocking ? 2 : 1

                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    Timer { id: passPulseTimer; interval: 140 }

                    transform: Translate { id: shakeTx; x: 0 }
                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: shakeTx; property: "x"; to: -10; duration: 45 }
                        NumberAnimation { target: shakeTx; property: "x"; to: 10; duration: 45 }
                        NumberAnimation { target: shakeTx; property: "x"; to: -7; duration: 45 }
                        NumberAnimation { target: shakeTx; property: "x"; to: 7; duration: 45 }
                        NumberAnimation { target: shakeTx; property: "x"; to: 0; duration: 45 }
                    }
                    Connections { target: root; function onAuthErrorChanged() { if (root.authError) shakeAnim.restart() } }

                    // Бегущий сканер по нижнему краю поля при проверке пароля
                    Rectangle {
                        id: scanBeam
                        visible: root.authenticating
                        height: 2; width: 90; radius: 1
                        anchors.bottom: parent.bottom
                        color: "#eceff4"
                        SequentialAnimation on x {
                            running: root.authenticating
                            loops: Animation.Infinite
                            NumberAnimation { from: -90; to: 268; duration: 650; easing.type: Easing.InOutQuad }
                        }
                    }

                    // Скрытый TextInput для перехвата клавиатуры
                    TextInput {
                        id: passInput
                        anchors.fill: parent
                        opacity: 0
                        focus: hudGrid.isLockMode
                        echoMode: TextInput.Password
                        text: root.passwordText
                        onTextChanged: {
                            root.passwordText = text
                            root.authError = false
                            passPulseTimer.restart()
                        }
                        onAccepted: {
                            if (!root.authenticating && text.length > 0) {
                                root.authenticating = true; root.authError = false; root.statusText = "ИДЕНТИФИКАЦИЯ..."; pam.start()
                            }
                        }
                    }

                    Item {
                        anchors.fill: parent

                        // Подсказка строго по центру, пока пароль пустой
                        Text {
                            anchors.centerIn: parent
                            text: "КЛЮЧ ДОСТУПА"
                            color: "#4c566a"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            font.bold: true
                            opacity: root.passwordText.length === 0 ? 1.0 : 0.0
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }

                        // Тактические квадраты строго по центру (без мерцания старых символов)
                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            Repeater {
                                model: 18
                                Rectangle {
                                    property bool active: index < root.passwordText.length
                                    visible: active || opacity > 0.01
                                    width: active ? 9 : 0
                                    height: 9
                                    radius: 2
                                    color: root.authError ? "#bf616a" : (root.unlocking ? "#ffffff" : "#eceff4")
                                    opacity: active ? 1.0 : 0.0
                                    scale: active ? 1.0 : 0.4

                                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                                    Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
                                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }
                                }
                            }
                        }

                        // Аккуратная кнопка ❯ справа (появляется при вводе)
                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 28; radius: 8
                            color: enterBtnM.containsMouse ? "#8892b0" : "#708090"
                            opacity: root.passwordText.length > 0 ? 1.0 : 0.0
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Text { anchors.centerIn: parent; text: "❯"; color: "#ffffff"; font.bold: true }
                            MouseArea { id: enterBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: passInput.accepted() }
                        }
                    }
                }

                Rectangle {
                    visible: !hudGrid.isLockMode
                    Layout.alignment: Qt.AlignHCenter
                    width: 160; height: 36; radius: 10
                    color: closeDashMouse.containsMouse ? "#708090" : "#1e232d"
                    border.color: root.themeAccent; border.width: 1
                    Text { anchors.centerIn: parent; text: "Скрыть HUD [Esc]"; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
                    MouseArea { id: closeDashMouse; anchors.fill: parent; hoverEnabled: true; onClicked: { root.dashboardOpen = false; root.playerExpanded = false } }
                }
            }
        }

        // 3. ПРАВЫЙ БЛОК: Плеер поднимается и занимает всю высоту правой карточки (280x340)
        Rectangle {
            id: playerCard
            Layout.preferredWidth: 280
            Layout.preferredHeight: 340
            radius: 20
            color: "#dd161a22"
            border.color: root.playerExpanded ? "#a9b7c6" : "#44708090"
            border.width: 1
            clip: true
            property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

            Timer {
                interval: 400; running: (root.locked || root.dashboardOpen) && playerCard.player && playerCard.player.isPlaying; repeat: true
                onTriggered: playerCard.player.positionChanged()
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12
                opacity: root.playerExpanded ? 0.0 : 1.0
                Behavior on opacity { NumberAnimation { duration: 200 } }

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "УВЕДОМЛЕНИЯ (" + notifHistory.count + ")"; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true; Layout.fillWidth: true }
                    Text {
                        visible: notifHistory.count > 0
                        text: "Очистить"
                        color: clearNotifM.containsMouse ? "#eceff4" : "#708090"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                        MouseArea { id: clearNotifM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: notifHistory.clear() }
                    }
                }

                // Пустая заглушка, когда уведомлений нет
                Rectangle {
                    visible: notifHistory.count === 0
                    Layout.fillWidth: true; Layout.preferredHeight: 92; radius: 14; color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                    Column {
                        anchors.centerIn: parent; spacing: 4
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Honorbook // Niri"; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 12 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Новых уведомлений нет"; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                    }
                }

                // Список входящих уведомлений
                ListView {
                    visible: notifHistory.count > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 155
                    clip: true
                    spacing: 6
                    model: notifHistory
                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 56
                        radius: 12
                        color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                        Column {
                            anchors.fill: parent; anchors.margins: 8; spacing: 2
                            RowLayout {
                                width: parent.width
                                Text { text: model.summary; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                                Text { text: model.timeStr; color: root.themeAccent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9 }
                            }
                            Text { width: parent.width; text: model.body !== "" ? model.body : model.appName; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; elide: Text.ElideRight }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }

            Rectangle {
                id: risingPlayer
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 18
                height: root.playerExpanded ? (parent.height - 36) : 112
                radius: 16
                color: compactPlayerMouse.containsMouse && !root.playerExpanded ? "#252b37" : "#1e232d"
                border.color: root.playerExpanded ? "#708090" : (compactPlayerMouse.containsMouse ? "#708090" : "transparent")
                border.width: 1

                Behavior on height { NumberAnimation { duration: 560; easing.type: Easing.InOutCubic } }
                Behavior on color { ColorAnimation { duration: 220 } }
                Behavior on border.color { ColorAnimation { duration: 220 } }

                MouseArea {
                    id: compactPlayerMouse
                    anchors.fill: parent; enabled: !root.playerExpanded; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.playerExpanded = true
                }

                Rectangle {
                    z: 10; visible: root.playerExpanded
                    anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 10
                    width: 28; height: 28; radius: 14
                    color: closeP.containsMouse ? "#708090" : "#161a22"
                    border.color: root.themeAccent; border.width: 1
                    Text { anchors.centerIn: parent; text: "✕"; color: "#eceff4"; font.pixelSize: 12; font.bold: true }
                    MouseArea { id: closeP; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.playerExpanded = false }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 14
                    opacity: root.playerExpanded ? 0.0 : 1.0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.InOutQuad } }

                    ClippingRectangle {
                        width: 78; height: 78; radius: 12; color: "#161a22"
                        border.color: root.themeAccent; border.width: 1
                        Text { anchors.centerIn: parent; text: "♫"; color: root.themeAccent; font.pixelSize: 28; visible: cCov.source == "" }
                        Image { id: cCov; anchors.fill: parent; source: (playerCard.player && playerCard.player.trackArtUrl) ? playerCard.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; cache: false; visible: source != "" }
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 4
                        MarqueeText { width: parent.width; text: playerCard.player ? (playerCard.player.trackTitle || "Нет трека") : "Нет музыки"; color: "#eceff4"; fontSize: 13; bold: true; centerWhenShort: false }
                        Text { width: parent.width; text: playerCard.player ? (playerCard.player.trackArtist || "Неизвестный автор") : "Нажмите для плеера"; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8
                    opacity: root.playerExpanded ? 1.0 : 0.0
                    visible: opacity > 0.01
                    scale: root.playerExpanded ? 1.0 : 0.94
                    Behavior on opacity { NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
                    Behavior on scale { NumberAnimation { duration: 520; easing.type: Easing.InOutCubic } }

                    ClippingRectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 4
                        width: 124; height: 124; radius: 14; color: "#161a22"
                        border.color: root.themeAccent; border.width: 1
                        Text { anchors.centerIn: parent; text: "♫"; color: root.themeAccent; font.pixelSize: 36; visible: bCov.source == "" }
                        Image { id: bCov; anchors.fill: parent; source: (playerCard.player && playerCard.player.trackArtUrl) ? playerCard.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; cache: false; visible: source != "" }
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 2
                        MarqueeText { width: parent.width; text: playerCard.player ? (playerCard.player.trackTitle || "Нет трека") : "Нет музыки"; color: "#eceff4"; fontSize: 13; bold: true; centerWhenShort: true }
                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: playerCard.player ? (playerCard.player.trackArtist || "") : ""; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; elide: Text.ElideRight }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Rectangle {
                            id: cardSeekBar
                            Layout.fillWidth: true
                            height: 6; radius: 3; color: "#14171d"
                            property real progress: (playerCard.player && playerCard.player.length > 0) ? Math.min(1.0, Math.max(0.0, playerCard.player.position / playerCard.player.length)) : 0

                            Rectangle { width: cardSeekBar.width * cardSeekBar.progress; height: parent.height; radius: 3; color: root.themeAccentBright }
                            Rectangle {
                                x: Math.max(0, Math.min(cardSeekBar.width - width, cardSeekBar.width * cardSeekBar.progress - width / 2))
                                anchors.verticalCenter: parent.verticalCenter
                                width: 12; height: 12; radius: 6; color: "#ffffff"
                            }
                            MouseArea {
                                anchors.fill: parent; anchors.topMargin: -8; anchors.bottomMargin: -8
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (mouse) => {
                                    if (playerCard.player && playerCard.player.length > 0) {
                                        let sec = Math.floor(Math.max(0, Math.min(1, mouse.x / cardSeekBar.width)) * playerCard.player.length)
                                        Quickshell.execDetached(["playerctl", "position", sec.toString()])
                                        playerCard.player.position = sec
                                    }
                                }
                                onPositionChanged: (mouse) => {
                                    if (pressed && playerCard.player && playerCard.player.length > 0) {
                                        let sec = Math.floor(Math.max(0, Math.min(1, mouse.x / cardSeekBar.width)) * playerCard.player.length)
                                        Quickshell.execDetached(["playerctl", "position", sec.toString()])
                                        playerCard.player.position = sec
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: playerCard.player ? root.formatSec(playerCard.player.position) : "00:00"; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                            Item { Layout.fillWidth: true }
                            Text { text: playerCard.player ? root.formatSec(playerCard.player.length) : "00:00"; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 24
                        Text { text: "⏮"; color: "#eceff4"; font.pixelSize: 18; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (playerCard.player) playerCard.player.previous() } }
                        Rectangle {
                            width: 36; height: 36; radius: 18; color: root.themeAccent
                            Text { anchors.centerIn: parent; text: (playerCard.player && playerCard.player.isPlaying) ? "⏸" : "▶"; color: "#ffffff"; font.pixelSize: 16 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (playerCard.player) playerCard.player.togglePlaying() }
                        }
                        Text { text: "⏭"; color: "#eceff4"; font.pixelSize: 18; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (playerCard.player) playerCard.player.next() } }
                    }
                }
            }
        }
    }

    // Всплывающие уведомления в правом верхнем углу экрана
    PanelWindow {
        visible: activePopups.count > 0 && !root.locked
        anchors { top: true; right: true }
        margins { top: 52; right: 16 }
        implicitWidth: 320
        implicitHeight: activePopups.count * 78
        color: "transparent"

        Column {
            anchors.fill: parent
            spacing: 8

            Repeater {
                model: activePopups
                Rectangle {
                    width: 320
                    height: 70
                    radius: 14
                    color: "#ee161a22"
                    border.color: root.themeAccent
                    border.width: 1

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: activePopups.remove(index)
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 4
                        RowLayout {
                            width: parent.width
                            Text { text: model.summary; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: model.appName; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                        }
                        Text {
                            width: parent.width
                            text: model.body !== "" ? model.body : "Новое системное сообщение"
                            color: root.themeAccentBright
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }

        // Выпадающее меню Wi-Fi сетей (плавный выезд + крупный шрифт + анимация подключения)
    PanelWindow {
        id: wifiWin
        visible: root.wifiOpen || wifiCard.opacity > 0.01
        anchors { top: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        margins { top: 38; right: 16 }
        implicitWidth: 350
        implicitHeight: 410
        color: "transparent"
        focusable: root.wifiOpen

        Keys.onEscapePressed: root.wifiOpen = false

        Rectangle {
            id: wifiCard
            HoverHandler { onPointChanged: root.resetPopoverTimer() }
            TapHandler { onTapped: root.resetPopoverTimer() }
            anchors.left: parent.left; anchors.right: parent.right
            height: 396
            y: root.wifiOpen ? 0 : -24
            opacity: root.wifiOpen ? 1.0 : 0.0
            scale: root.wifiOpen ? 1.0 : 0.96
            radius: 20
            color: root.themeBg
            border.color: root.wifiConnecting ? "#eceff4" : "#708090"
            border.width: 1
            clip: true

            Behavior on y { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
            Behavior on border.color { ColorAnimation { duration: 250 } }

            // Бегущая полоса сканера при подключении к Wi-Fi
            Rectangle {
                visible: root.wifiConnecting
                height: 3; width: 120; radius: 1.5
                anchors.top: parent.top
                color: root.themeAccentBright
                SequentialAnimation on x {
                    running: root.wifiConnecting
                    loops: Animation.Infinite
                    NumberAnimation { from: -120; to: 350; duration: 750; easing.type: Easing.InOutQuad }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    Text { text: "WI-FI СЕТИ"; color: (root.isLightTheme ? "#0f172a" : "#eceff4"); font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 15; Layout.fillWidth: true }
                    Text {
                        text: "↻"
                        color: scanBtnM.containsMouse ? "#ffffff" : "#a9b7c6"
                        font.pixelSize: 19
                        rotation: root.wifiConnecting ? 360 : 0
                        Behavior on rotation { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
                        MouseArea {
                            id: scanBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.wifiStatus = "Сканирование эфира..."; wifiList.clear(); wifiScanProc.running = true }
                        }
                    }
                    Text {
                        text: "✕"
                        color: closeWifiM.containsMouse ? "#ffffff" : "#a9b7c6"
                        font.pixelSize: 16
                        MouseArea { id: closeWifiM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.wifiOpen = false }
                    }
                }

                Rectangle {
                    visible: root.wifiTargetSsid !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: 84
                    radius: 14
                    color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                    border.color: root.themeAccentBright; border.width: 1

                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 12; spacing: 8
                        Text { text: "Пароль: " + root.wifiTargetSsid; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 13; elide: Text.ElideRight; Layout.fillWidth: true }
                        RowLayout {
                            Layout.fillWidth: true
                            Rectangle {
                                Layout.fillWidth: true; height: 32; radius: 9; color: "#14171d"
                                TextInput {
                                    id: wifiPassField
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: "#ffffff"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14
                                    echoMode: TextInput.Password; focus: root.wifiTargetSsid !== ""
                                    text: root.wifiPassInput; onTextChanged: { root.wifiPassInput = text; root.resetPopoverTimer() }
                                    onAccepted: {
                                        root.wifiConnecting = true
                                        root.wifiStatus = "Подключение к " + root.wifiTargetSsid + "..."
                                        wifiConnectProc.cmdArgs = ["nmcli", "dev", "wifi", "connect", root.wifiTargetSsid, "password", root.wifiPassInput]
                                        wifiConnectProc.running = true
                                    }
                                }
                            }
                            Rectangle {
                                width: 36; height: 32; radius: 9; color: root.themeAccent
                                Text { anchors.centerIn: parent; text: "❯"; color: "#ffffff"; font.pixelSize: 14; font.bold: true }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: wifiPassField.accepted() }
                            }
                        }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: wifiList

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 48
                        radius: 12
                        color: model.inUse ? "#28303d" : (netItemM.containsMouse ? "#242a37" : "#1e232d")
                        border.color: model.inUse ? root.themeAccentBright : (netItemM.containsMouse ? "#708090" : "transparent")
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Behavior on border.color { ColorAnimation { duration: 160 } }

                        MouseArea {
                            id: netItemM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (model.inUse || root.wifiConnecting) return
                                root.wifiConnecting = true
                                root.wifiStatus = "Подключение к " + model.ssid + "..."
                                if (!model.secure) {
                                    wifiConnectProc.cmdArgs = ["nmcli", "dev", "wifi", "connect", model.ssid]
                                    wifiConnectProc.running = true
                                } else {
                                    root.wifiTargetSsid = model.ssid
                                    root.wifiPassInput = ""
                                    wifiConnectProc.cmdArgs = ["nmcli", "con", "up", model.ssid]
                                    wifiConnectProc.running = true
                                }
                            }
                        }

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
                            Text { text: model.inUse ? "✓" : "◈"; color: model.inUse ? root.themeAccentBright : "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 }
                            Text { text: model.ssid; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: model.inUse; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: model.secure ? "•" : ""; font.pixelSize: 12 }
                            Text { text: "◈" + " " + model.signal + "%"; color: "#ffffff"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true }
                        }
                    }
                }

                Text {
                    visible: root.wifiStatus !== ""
                    text: root.wifiStatus
                    color: root.wifiStatus.startsWith("✓") ? "#eceff4" : (root.wifiStatus.startsWith("✕") ? "#bf616a" : "#a9b7c6")
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                    font.bold: true
                }
            }
        }
    }

    // Выпадающий слайдер громкости (плавный выезд + крупный шрифт)
    PanelWindow {
        id: audioWin
        visible: root.audioOpen || audioCard.opacity > 0.01
        anchors { top: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        margins { top: 38; right: 16 }
        implicitWidth: 330
        implicitHeight: 135
        color: "transparent"
        focusable: root.audioOpen

        Keys.onEscapePressed: root.audioOpen = false

        Rectangle {
            id: audioCard
            HoverHandler { onPointChanged: root.resetPopoverTimer() }
            TapHandler { onTapped: root.resetPopoverTimer() }
            anchors.left: parent.left; anchors.right: parent.right
            height: 122
            y: root.audioOpen ? 0 : -24
            opacity: root.audioOpen ? 1.0 : 0.0
            scale: root.audioOpen ? 1.0 : 0.96
            radius: 20
            color: root.themeBg
            border.color: root.themeAccent
            border.width: 1

            Behavior on y { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text { text: "ГРОМКОСТЬ"; color: (root.isLightTheme ? "#0f172a" : "#eceff4"); font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 15; Layout.fillWidth: true }
                    Text { text: root.volumeLevel + "%"; color: root.audioMuted ? root.themeAccent : root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 15 }
                    Text {
                        text: "✕"; color: closeAudM.containsMouse ? "#ffffff" : "#a9b7c6"; font.pixelSize: 16
                        MouseArea { id: closeAudM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.audioOpen = false }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Rectangle {
                        width: 40; height: 40; radius: 12
                        color: root.audioMuted ? root.themeAccent : Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.24))
                        border.color: root.themeAccent; border.width: 1
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Text { anchors.centerIn: parent; text: root.audioMuted ? "✕" : (root.volumeLevel < 50 ? "♪" : "♫"); color: root.audioMuted ? "#ffffff" : "#ffffff"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 18 }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.audioMuted = !root.audioMuted
                                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                            }
                        }
                    }

                    Rectangle {
                        id: volSlider
                        Layout.fillWidth: true
                        height: 10; radius: 5; color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))

                        Rectangle {
                            width: volSlider.width * Math.min(1.0, root.volumeLevel / 100.0)
                            height: parent.height; radius: 5
                            color: root.isLightTheme ? "#ffffff" : root.themeAccentBright; border.color: root.isLightTheme ? "#0f172a" : "transparent"; border.width: root.isLightTheme ? 1 : 0
                            Behavior on width { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }
                        }
                        Rectangle {
                            x: Math.max(0, Math.min(volSlider.width - width, volSlider.width * (root.volumeLevel / 100.0) - width / 2))
                            anchors.verticalCenter: parent.verticalCenter
                            color: root.isLightTheme ? "#ffffff" : root.themeAccentBright; border.color: root.isLightTheme ? "#0f172a" : "transparent"; border.width: root.isLightTheme ? 1 : 0
                        }

                        MouseArea {
                            anchors.fill: parent; anchors.topMargin: -12; anchors.bottomMargin: -12
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (mouse) => {
                                let pct = Math.round(Math.max(0, Math.min(100, (mouse.x / volSlider.width) * 100)))
                                root.volumeLevel = pct
                                root.audioMuted = false
                                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"])
                                Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"])
                            }
                            onPositionChanged: (mouse) => {
                                if (pressed) {
                                    let pct = Math.round(Math.max(0, Math.min(100, (mouse.x / volSlider.width) * 100)))
                                    root.volumeLevel = pct
                                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"])
                                }
                            }
                        }
                    }
                }
            }
        }
    }

// Выпадающая карточка батареи (плавный выезд + анимированная шкала + оставшееся время)
PanelWindow {
id: batWin
visible: root.batteryOpen || batCard.opacity > 0.01
anchors { top: true; right: true }
exclusionMode: ExclusionMode.Ignore
        margins { top: 38; right: 16 }
implicitWidth: 320
implicitHeight: 165
color: "transparent"
focusable: root.batteryOpen

Keys.onEscapePressed: root.batteryOpen = false

Rectangle {
id: batCard
            HoverHandler { onPointChanged: root.resetPopoverTimer() }
            TapHandler { onTapped: root.resetPopoverTimer() }
anchors.left: parent.left; anchors.right: parent.right
height: 150
y: root.batteryOpen ? 0 : -24
opacity: root.batteryOpen ? 1.0 : 0.0
scale: root.batteryOpen ? 1.0 : 0.96
radius: 20
color: root.themeBg
border.color: root.themeAccent
border.width: 1

Behavior on y { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
Behavior on scale { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }

ColumnLayout {
anchors.fill: parent
anchors.margins: 18
spacing: 12

RowLayout {
Layout.fillWidth: true
spacing: 10
Text { text: "БАТАРЕЯ"; color: (root.isLightTheme ? "#0f172a" : (root.isLightTheme ? "#0f172a" : (root.isLightTheme ? "#0f172a" : "#eceff4"))); font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 15; Layout.fillWidth: true }
Text { text: root.batPercent + "%"; color: root.batPercent <= 20 ? "#bf616a" : (root.isLightTheme ? "#0f172a" : (root.isLightTheme ? "#0f172a" : "#eceff4")); font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 15 }
Text {
text: "✕"; color: closeBatM.containsMouse ? "#ffffff" : "#a9b7c6"; font.pixelSize: 16
MouseArea { id: closeBatM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.batteryOpen = false }
}
}

// Анимированная шкала заряда
Rectangle {
Layout.fillWidth: true
height: 12; radius: 6; color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))

Rectangle {
width: parent.width * Math.min(1.0, Math.max(0.05, root.batPercent / 100.0))
height: parent.height; radius: 6
                        color: root.isLightTheme ? "#ffffff" : root.themeAccentBright; border.color: root.isLightTheme ? "#0f172a" : "transparent"; border.width: root.isLightTheme ? 1 : 0
Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
}
}

// Статус и оставшееся время в часах и минутах
RowLayout {
Layout.fillWidth: true
Text { text: root.batStatus + (root.batPower !== "" ? " (" + root.batPower + ")" : ""); color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; Layout.fillWidth: true }
Text { text: " " + root.batTimeLeft; color: root.themeAccentBright; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 13 }
}
}
}
}

// Оверлей Дашборда



    PanelWindow {
        visible: root.dashboardOpen && !root.locked
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#880e1116"
        focusable: true

        Keys.onEscapePressed: { root.dashboardOpen = false; root.playerExpanded = false }
        MouseArea { anchors.fill: parent; onClicked: { root.dashboardOpen = false; root.playerExpanded = false } }

        Item {
            anchors.centerIn: parent
            width: 940; height: 340
            TacticalHudGrid { id: dashGrid; anchors.fill: parent; isLockMode: false;  }
            
        }
    }

        // Выпадающий широкий Календарь с отметками и напоминаниями на русском
    PanelWindow {
        id: calWin
        visible: root.calendarOpen || calCard.opacity > 0.01
        anchors { top: true }
        exclusionMode: ExclusionMode.Ignore
        margins { top: 38 }
        implicitWidth: 440
        implicitHeight: root.selectedDateKey !== "" ? 505 : 395
        color: "transparent"
        focusable: root.calendarOpen

        Keys.onEscapePressed: { root.calendarOpen = false; root.selectedDateKey = "" }

        Rectangle {
            id: calCard
            HoverHandler { onPointChanged: root.resetPopoverTimer() }
            TapHandler { onTapped: root.resetPopoverTimer() }
            anchors.left: parent.left; anchors.right: parent.right
            height: root.selectedDateKey !== "" ? 490 : 380
            y: root.calendarOpen ? 0 : -24
            opacity: root.calendarOpen ? 1.0 : 0.0
            scale: root.calendarOpen ? 1.0 : 0.94
            transformOrigin: Item.Top
            radius: 20
            color: root.themeBg
            border.color: root.themeAccent
            border.width: 1
            clip: true

            Behavior on height { NumberAnimation { duration: 420; easing.type: Easing.OutQuint } }
            Behavior on y { NumberAnimation { duration: 480; easing.type: Easing.OutQuint } }
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 480; easing.type: Easing.OutQuint } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        width: 34; height: 34; radius: 10
                        color: prevMonM.containsMouse ? "#28303d" : "#1e232d"
                        Text { anchors.centerIn: parent; text: "◀"; color: "#eceff4"; font.pixelSize: 13 }
                        MouseArea {
                            id: prevMonM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.calMonth === 0) { root.calMonth = 11; root.calYear -= 1 }
                                else root.calMonth -= 1
                                root.buildCalendar()
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.calHeaderTitle
                        color: (root.isLightTheme ? "#0f172a" : "#eceff4")
                        font.family: "JetBrainsMono Nerd Font"
                        font.bold: true
                        font.pixelSize: 16
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                let n = new Date()
                                root.calYear = n.getFullYear(); root.calMonth = n.getMonth()
                                root.buildCalendar()
                            }
                        }
                    }

                    Rectangle {
                        width: 34; height: 34; radius: 10
                        color: nextMonM.containsMouse ? "#28303d" : "#1e232d"
                        Text { anchors.centerIn: parent; text: "▶"; color: "#ffffff"; font.pixelSize: 13 }
                        MouseArea {
                            id: nextMonM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.calMonth === 11) { root.calMonth = 0; root.calYear += 1 }
                                else root.calMonth += 1
                                root.buildCalendar()
                            }
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 6

                    Repeater {
                        model: ["ПН", "ВТ", "СР", "ЧТ", "ПТ", "СБ", "ВС"]
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            color: index >= 5 ? (root.isLightTheme ? "#0f172a" : "#a9b7c6") : "#8892b0"
                            font.family: "JetBrainsMono Nerd Font"
                            font.bold: true
                            font.pixelSize: 12
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 245
                    columns: 7
                    columnSpacing: 6
                    rowSpacing: 6

                    Repeater {
                        model: root.calDays
                        Rectangle {
                            property bool isSelected: modelData.dateKey !== "" && modelData.dateKey === root.selectedDateKey
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 10
                            color: modelData.isToday ? "#ffffff" : (isSelected ? "#323b4b" : (modelData.day !== "" && dayM.containsMouse ? "#28303d" : (modelData.day !== "" ? "#1e232d" : "transparent")))
                            border.color: isSelected && !modelData.isToday ? "#ffffff" : (modelData.hasNote && !modelData.isToday ? "#708090" : "transparent")
                            border.width: 1
                            Behavior on color { ColorAnimation { duration: 150 } }

                            MouseArea {
                                id: dayM
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: modelData.day !== ""
                                cursorShape: modelData.day !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (root.selectedDateKey === modelData.dateKey) {
                                        root.selectedDateKey = ""
                                    } else {
                                        root.selectedDateKey = modelData.dateKey
                                        let monthsGen = ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"]
                                        root.selectedDateLabel = modelData.day + " " + monthsGen[root.calMonth] + " " + root.calYear
                                        root.noteDraftText = (root.calNotes && root.calNotes[modelData.dateKey]) ? root.calNotes[modelData.dateKey] : ""
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: modelData.hasNote ? -3 : 0
                                text: modelData.day
                                color: modelData.isToday ? "#14171d" : (modelData.isWeekend ? "#cbd5e1" : "#ffffff")
                                font.family: "JetBrainsMono Nerd Font"
                                font.bold: modelData.isToday || modelData.hasNote
                                font.pixelSize: 14
                            }

                            // Точка-индикатор заметки под числом
                            Rectangle {
                                visible: modelData.hasNote
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 5
                                width: 5; height: 5; radius: 2.5
                                color: modelData.isToday ? "#14171d" : "#ffffff"
                            }
                        }
                    }
                }

                // Панель добавления/редактирования заметки на выбранный день
                Rectangle {
                    visible: root.selectedDateKey !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: 94
                    radius: 14
                    color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                    border.color: root.themeAccent
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "📌 " + root.selectedDateLabel; color: "#ffffff"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 12; Layout.fillWidth: true }
                            Text {
                                text: "✕"; color: "#ffffff"; font.pixelSize: 13
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedDateKey = "" }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true; height: 34; radius: 9; color: "#14171d"
                                TextInput {
                                    id: noteInputField
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: "#ffffff"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13
                                    focus: root.selectedDateKey !== ""
                                    text: root.noteDraftText
                                    onTextChanged: { root.noteDraftText = text; root.resetPopoverTimer() }
                                    onAccepted: saveNoteBtnM.clicked(null)

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Введите напоминание..."
                                        color: "#4c566a"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 12
                                        visible: noteInputField.text.length === 0
                                    }
                                }
                            }

                            Rectangle {
                                width: 38; height: 34; radius: 9; color: root.themeAccent
                                Text { anchors.centerIn: parent; text: "✓"; color: "#ffffff"; font.bold: true; font.pixelSize: 15 }
                                MouseArea {
                                    id: saveNoteBtnM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        saveNoteProc.cmdArgs = ["python3", "/home/glebkudr/.config/quickshell/cal_notes.py", "set", root.selectedDateKey, root.noteDraftText]
                                        saveNoteProc.running = true
                                        let n = new Date()
                                        let todayStr = n.getFullYear() + "-" + ((n.getMonth()+1)<10?"0":"") + (n.getMonth()+1) + "-" + (n.getDate()<10?"0":"") + n.getDate()
                                        if (root.selectedDateKey === todayStr && root.noteDraftText.trim() !== "") {
                                            Quickshell.execDetached(["notify-send", "📅 Напоминание на сегодня", root.noteDraftText.trim()])
                                        }
                                        root.selectedDateKey = ""
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Выпадающее меню Bluetooth (плавный выезд + скан + подключение + автозакрытие 15 сек)
    PanelWindow {
        id: btWin
        visible: root.btOpen || btCard.opacity > 0.01
        anchors { top: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        margins { top: 38; right: 16 }
        implicitWidth: 350
        implicitHeight: 410
        color: "transparent"
        focusable: root.btOpen

        Keys.onEscapePressed: root.btOpen = false

        Rectangle {
            id: btCard
            HoverHandler { onPointChanged: root.resetPopoverTimer() }
            TapHandler { onTapped: root.resetPopoverTimer() }
            anchors.left: parent.left; anchors.right: parent.right
            height: 396
            y: root.btOpen ? 0 : -24
            opacity: root.btOpen ? 1.0 : 0.0
            scale: root.btOpen ? 1.0 : 0.96
            radius: 20
            color: root.themeBg
            border.color: root.btBusy ? "#eceff4" : "#708090"
            border.width: 1
            clip: true

            Behavior on y { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
            Behavior on border.color { ColorAnimation { duration: 250 } }

            // Бегущая полоса сканера при поиске или подключении устройства
            Rectangle {
                visible: root.btBusy
                height: 3; width: 120; radius: 1.5
                anchors.top: parent.top
                color: root.themeAccentBright
                SequentialAnimation on x {
                    running: root.btBusy
                    loops: Animation.Infinite
                    NumberAnimation { from: -120; to: 350; duration: 750; easing.type: Easing.InOutQuad }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text { text: "BLUETOOTH"; color: (root.isLightTheme ? "#0f172a" : "#eceff4"); font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 15; Layout.fillWidth: true }

                    // Тумблер питания Bluetooth (ВКЛ / ВЫКЛ)
                    Rectangle {
                        width: 54; height: 26; radius: 13
                        color: root.btPowered ? root.themeAccentBright : "#1e232d"
                        border.color: root.themeAccent; border.width: 1
                        Behavior on color { ColorAnimation { duration: 200 } }
                        Text {
                            anchors.centerIn: parent
                            text: root.btPowered ? "ВКЛ" : "ВЫКЛ"
                            color: root.btPowered ? (root.isLightTheme ? "#ffffff" : "#14171d") : "#8892b0"
                            font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 11
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.resetPopoverTimer()
                                root.btBusy = true
                                if (root.btPowered) {
                                    root.btStatus = "Выключение..."
                                    btActionProc.cmdArgs = ["bluetoothctl", "power", "off"]
                                } else {
                                    root.btStatus = "Включение..."
                                    btActionProc.cmdArgs = ["sh", "-c", "rfkill unblock bluetooth && bluetoothctl power on"]
                                }
                                btActionProc.running = true
                            }
                        }
                    }

                    // Кнопка повторного сканирования ↻
                    Text {
                        visible: root.btPowered
                        text: "↻"
                        color: btScanM.containsMouse ? "#ffffff" : "#a9b7c6"
                        font.pixelSize: 19
                        MouseArea {
                            id: btScanM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.resetPopoverTimer()
                                root.btBusy = true; root.btStatus = "Сканирование..."
                                btList.clear(); btScanProc.running = true
                            }
                        }
                    }

                    Text {
                        text: "✕"
                        color: closeBtM.containsMouse ? "#ffffff" : "#a9b7c6"
                        font.pixelSize: 16
                        MouseArea { id: closeBtM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.btOpen = false }
                    }
                }

                // Список Bluetooth-устройств
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: btList

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 48
                        radius: 12
                        color: model.connected ? "#28303d" : (btDevM.containsMouse ? "#242a37" : "#1e232d")
                        border.color: model.connected ? root.themeAccentBright : (btDevM.containsMouse ? "#708090" : "transparent")
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Behavior on border.color { ColorAnimation { duration: 160 } }

                        MouseArea {
                            id: btDevM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.resetPopoverTimer()
                                if (root.btBusy) return
                                root.btBusy = true
                                if (model.connected) {
                                    root.btStatus = "Отключение " + model.devName + "..."
                                    btActionProc.cmdArgs = ["bluetoothctl", "disconnect", model.mac]
                                } else {
                                    root.btStatus = "Подключение к " + model.devName + "..."
                                    btActionProc.cmdArgs = ["sh", "-c", "bluetoothctl trust " + model.mac + " >/dev/null 2>&1; bluetoothctl connect " + model.mac]
                                }
                                btActionProc.running = true
                            }
                        }

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 8

                            // Умная иконка устройства (наушники, колонка, мышь, клавиатура, геймпад)
                            Text {
                                text: model.iconChar
                                color: model.connected ? root.themeAccentBright : "#8892b0"
                                font.pixelSize: 15
                            }

                            // Название устройства и статус подключения
                            Column {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    width: parent.width
                                    text: model.devName
                                    color: "#eceff4"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                    font.bold: model.connected
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: model.connected ? "Подключено" : (model.paired ? "Сохранено" : "Доступно")
                                    color: model.connected ? "#a3be8c" : "#8892b0"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                }
                            }

                            // Процент заряда батареи наушников/мыши (если устройство передаёт заряд)
                            Rectangle {
                                visible: model.bat !== ""
                                width: 48; height: 22; radius: 7
                                color: "#14171d"
                                border.color: root.themeAccent; border.width: 1
                                Text {
                                    anchors.centerIn: parent
                                    text: "🔋" + model.bat + "%"
                                    color: "#eceff4"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                            }

                            // Кнопка «Забыть устройство» для сопряжённых гаджетов
                            Rectangle {
                                visible: model.paired
                                width: 26; height: 26; radius: 8
                                color: forgetBtM.containsMouse ? "#bf616a" : "#14171d"
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: "🗑"
                                    color: "#eceff4"
                                    font.pixelSize: 11
                                }
                                MouseArea {
                                    id: forgetBtM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.resetPopoverTimer()
                                        if (root.btBusy) return
                                        root.btBusy = true
                                        root.btStatus = "Удаление " + model.devName + "..."
                                        btActionProc.cmdArgs = ["bluetoothctl", "remove", model.mac]
                                        btActionProc.running = true
                                    }
                                }
                            }
                        }
                    }
                }

                // Статусная строка
                Text {
                    visible: root.btStatus !== ""
                    text: root.btStatus
                    color: root.btStatus.startsWith("✓") ? "#eceff4" : (root.btStatus.startsWith("✕") ? "#bf616a" : "#a9b7c6")
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                    font.bold: true
                }
            }
        }
    }

            // Выпадающий виджет мирового времени 5x2 (10 городов с живыми циферблатами)
    PanelWindow {
        id: wcWin
        visible: false
        anchors { top: true }
        exclusionMode: ExclusionMode.Ignore
        margins { top: 38 }
        implicitWidth: 700
        implicitHeight: 260
        color: "transparent"
        focusable: root.worldClockOpen

        Keys.onEscapePressed: root.worldClockOpen = false

        Connections {
            target: root
            function onWorldClockOpenChanged() {
                if (root.worldClockOpen) wcWin.visible = true
            }
        }

        Rectangle {
            id: wcCard
            clip: true

            // Полоска 15-секундного таймера автозакрытия
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                height: 3
                radius: 1.5
                color: root.themeAccentBright
                width: popoverAutoCloseTimer.running && root.worldClockOpen ? 0 : parent.width
                Behavior on width {
                    enabled: popoverAutoCloseTimer.running && root.worldClockOpen
                    NumberAnimation { duration: 15000; easing.type: Easing.Linear }
                }
            }
            HoverHandler { onPointChanged: root.resetPopoverTimer() }
            TapHandler { onTapped: root.resetPopoverTimer() }
            anchors.left: parent.left; anchors.right: parent.right
            height: 245
            y: root.worldClockOpen ? 0 : -16
            opacity: root.worldClockOpen ? 1.0 : 0.0
            onOpacityChanged: {
                if (opacity <= 0.01 && !root.worldClockOpen) wcWin.visible = false
            }
            radius: 20
            color: root.themeBg
            border.color: root.themeAccent
            border.width: 1

            Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

            GridLayout {
                anchors.fill: parent
                anchors.margins: 18
                columns: 5
                columnSpacing: 12
                rowSpacing: 12

                Repeater {
                    model: root.worldCities
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 16
                        color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                        border.color: modelData.city === "Москва" ? "#a9b7c6" : "#33708090"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                width: 82; height: 82

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 41
                                    color: "#14171d"
                                    border.color: modelData.city === "Москва" ? "#eceff4" : "#708090"
                                    border.width: 2

                                    Repeater {
                                        model: 12
                                        Item {
                                            anchors.fill: parent
                                            rotation: index * 30
                                            Rectangle {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                anchors.top: parent.top
                                                anchors.topMargin: 3
                                                width: index % 3 === 0 ? 2 : 1
                                                height: index % 3 === 0 ? 6 : 3
                                                color: index % 3 === 0 ? "#eceff4" : "#708090"
                                            }
                                        }
                                    }

                                    Item {
                                        anchors.fill: parent
                                        rotation: modelData.hAngle
                                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.verticalCenter; width: 3; height: 20; radius: 1.5; color: "#eceff4" }
                                    }

                                    Item {
                                        anchors.fill: parent
                                        rotation: modelData.mAngle
                                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.verticalCenter; width: 2; height: 29; radius: 1; color: root.themeAccentBright }
                                    }

                                    Item {
                                        anchors.fill: parent
                                        rotation: modelData.sAngle
                                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.verticalCenter; width: 1; height: 32; color: "#bf616a" }
                                    }

                                    Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: 2.5; color: "#eceff4" }
                                }
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                                    text: modelData.timeStr; color: "#eceff4"
                                    font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 15
                                }

                                Text {
                                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                                    text: modelData.city; color: modelData.city === "Москва" ? "#eceff4" : "#d8dee9"
                                    font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 12
                                }

                                Text {
                                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                                    text: modelData.country; color: root.themeAccent
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                                }
                            }
                        }
                    }
                }
            }
        }
    }

        // 1. Основные обои рабочего стола с нежным кроссфейдом (850 мс)
    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "desktop-wallpaper"
        exclusionMode: ExclusionMode.Ignore
        color: "#14171d"

        Image {
            anchors.fill: parent
            source: root.wallSrcA
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: root.useLayerB ? 0.0 : 1.0
            Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutSine } }
        }

        Image {
            anchors.fill: parent
            source: root.wallSrcB
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: root.useLayerB ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutSine } }
        }
    }

    // 2. Задний фон для обзора Niri (Mod + O) с нежным кроссфейдом и размытием
    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "backdrop"
        exclusionMode: ExclusionMode.Ignore
        color: "#14171d"

        Item {
            id: backdropStack
            anchors.fill: parent
            visible: false

            Image {
                anchors.fill: parent
                source: root.backSrcA
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: root.useLayerB ? 0.0 : 1.0
                Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutSine } }
            }

            Image {
                anchors.fill: parent
                source: root.backSrcB
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: root.useLayerB ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutSine } }
            }
        }

        MultiEffect {
            source: backdropStack
            anchors.fill: backdropStack
            blurEnabled: true
            blurMax: 32
            blur: 0.65
            brightness: -0.18
        }

        Rectangle {
            anchors.fill: parent
            color: "#4414171d"
        }
    }

    // Интерактивная карусель 5 тем (вызов по Mod + Shift + W)
    PanelWindow {
        id: themeWin
        visible: root.themeWheelOpen || themeOverlay.opacity > 0.01
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.themeWheelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        Rectangle {
            id: themeOverlay
            anchors.fill: parent
            color: "#b80d1015"
            opacity: root.themeWheelOpen ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent; onClicked: root.themeWheelOpen = false }

            // Управление с клавиатуры (← / → крутят темы, Enter / Esc закрывают)
            Item {
                focus: root.themeWheelOpen
                Keys.onLeftPressed: root.selectThemeByIndex(root.themeIndex - 1)
                Keys.onRightPressed: root.selectThemeByIndex(root.themeIndex + 1)
                Keys.onReturnPressed: root.themeWheelOpen = false
                Keys.onEscapePressed: root.themeWheelOpen = false
            }

            // Колёсико мыши тоже плавно крутит карусель тем
            WheelHandler {
                onWheel: (event) => {
                    if (event.angleDelta.y > 0 || event.angleDelta.x > 0) root.selectThemeByIndex(root.themeIndex - 1)
                    else root.selectThemeByIndex(root.themeIndex + 1)
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 26

                // Заголовок текущей выбранной темы
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.themesData[root.themeIndex].name.toUpperCase()
                        color: root.themesData[root.themeIndex].bright
                        font.family: "JetBrainsMono Nerd Font"
                        font.bold: true
                        font.pixelSize: 22
                        Behavior on color { ColorAnimation { duration: 300 } }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.themesData[root.themeIndex].sub + "  •  ← / → или колёсико  •  Enter — готово"
                        color: root.themeAccentBright
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                }

                // Горизонтальная 3D-карусель из 5 карточек тем
                Item {
                    width: 1120
                    height: 290

                    Repeater {
                        model: root.themesData.length
                        Rectangle {
                            property var itemData: root.themesData[index]
                            // Кольцевое смещение относительно активной карточки (-2, -1, 0, +1, +2)
                            property int rawDiff: index - root.themeIndex
                            property int count: root.themesData.length
                            property int relPos: ((index - root.themeIndex + count + 2) % count) - 2
                            visible: relPos <= 2
                            property bool isCenter: relPos === 0

                            width: 240
                            height: 250
                            radius: 20
                            color: "#161a22"
                            border.color: isCenter ? itemData.bright : "#44708090"
                            border.width: isCenter ? 2 : 1
                            z: 10 - Math.abs(relPos)

                            x: (parent.width / 2 - width / 2) + relPos * 215
                            y: (parent.height / 2 - height / 2) + Math.abs(relPos) * 14
                            scale: isCenter ? 1.12 : (Math.abs(relPos) === 1 ? 0.90 : 0.76)
                            opacity: isCenter ? 1.0 : (Math.abs(relPos) === 1 ? 0.78 : 0.45)

                            Behavior on x { NumberAnimation { duration: 480; easing.type: Easing.OutQuint } }
                            Behavior on y { NumberAnimation { duration: 480; easing.type: Easing.OutQuint } }
                            Behavior on scale { NumberAnimation { duration: 480; easing.type: Easing.OutQuint } }
                            Behavior on opacity { NumberAnimation { duration: 420; easing.type: Easing.OutQuint } }
                            Behavior on border.color { ColorAnimation { duration: 250 } }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (isCenter) root.themeWheelOpen = false
                                    else root.selectThemeByIndex(index)
                                }
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 10

                                // Превью обоев темы + круглая аватарка в углу
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 145

                                    ClippingRectangle {
                                        anchors.fill: parent
                                        radius: 14
                                        color: Qt.tint("#18151a", Qt.rgba(Qt.color(root.themeAccent).r, Qt.color(root.themeAccent).g, Qt.color(root.themeAccent).b, 0.25))
                                        Image {
                                            anchors.fill: parent
                                            source: itemData.wall
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                        }
                                    }

                                    // Мини-аватар темы в правом нижнем углу превью
                                    ClippingRectangle {
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.margins: 8
                                        width: 44; height: 44; radius: 22
                                        border.color: itemData.bright
                                        border.width: 2
                                        AnimatedImage {
                                            anchors.fill: parent
                                            source: itemData.avatar; playing: true; paused: false
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                        }
                                    }
                                }

                                // Название темы и цветовые кружки палитры
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: itemData.name
                                            color: itemData.bright
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.bold: true
                                            font.pixelSize: 13
                                        }
                                        Text {
                                            text: itemData.sub
                                            color: itemData.bright
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 10
                                            elide: Text.ElideRight
                                            width: parent.width
                                        }
                                    }

                                    Row {
                                        spacing: 4
                                        Rectangle { width: 12; height: 12; radius: 6; color: itemData.accent }
                                        Rectangle { width: 12; height: 12; radius: 6; color: itemData.bright }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Экран блокировки Wayland




    WlSessionLock {
        id: sessionLock
        locked: root.locked

        WlSessionLockSurface {
            Rectangle {
                id: lockRootRect
                anchors.fill: parent
                color: "#0e1116"
                property bool shown: false
                Component.onCompleted: shown = true
                opacity: (shown && !root.unlocking) ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 360; easing.type: Easing.InOutQuad } }

                Image { id: bgImg; anchors.fill: parent; source: "file:///home/glebkudr/Pictures/wallpapers/mecha.jpg"; fillMode: Image.PreserveAspectCrop; visible: false }
                MultiEffect { anchors.fill: bgImg; source: bgImg; blurEnabled: true; blurMax: 48; blur: 0.85; brightness: -0.25 }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 38
                    spacing: 2

                    Text {
                        id: bigClock
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: "#eceff4"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 96
                        font.bold: true
                        text: Qt.formatTime(new Date(), "HH:mm")
                        Timer {
                            interval: 1000; running: true; repeat: true
                            onTriggered: {
                                bigClock.text = Qt.formatTime(new Date(), "HH:mm")
                                bigDate.text = new Date().toLocaleDateString(Qt.locale("ru_RU"), "dddd, d MMMM").toUpperCase()
                            }
                        }
                    }

                    Text {
                        id: bigDate
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: root.themeAccentBright
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        font.bold: true
                        text: new Date().toLocaleDateString(Qt.locale("ru_RU"), "dddd, d MMMM").toUpperCase()
                    }
                }

                TacticalHudGrid {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 40
                    isLockMode: true
                    scale: root.unlocking ? 0.82 : (lockRootRect.shown ? 1.0 : 0.90)
                    Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.InBack } }
                }
            }
        }
    }
}
