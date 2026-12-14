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
        function lock() {
            root.dashboardOpen = false; root.playerExpanded = false
            root.passwordText = ""; root.authError = false; root.unlocking = false
            root.statusText = "СИСТЕМА ЗАБЛОКИРОВАНА"; root.locked = true
        }
        function toggleDashboard() {
            if (!root.locked) root.dashboardOpen = !root.dashboardOpen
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
                                Text { text: "Москва"; color: "#d8dee9"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 13 }
                            }
                            Text {
                                text: root.weatherExpanded ? "Нажмите для графиков ▴" : (root.weatherDesc + " • 7 дней ▾")
                                color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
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
                            Text { Layout.preferredWidth: 72; text: modelData.day; color: "#d8dee9"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: index === 0 }
                            Text { Layout.preferredWidth: 28; text: root.codeToIcon(modelData.code); color: "#eceff4"; font.pixelSize: 15 }
                            Item { Layout.fillWidth: true }
                            Text { text: modelData.max + "°"; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: true }
                            Text { text: "/ " + modelData.min + "°"; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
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
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 12; color: "#1e232d"
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(24, parent.height * (root.cpuUsage / 100.0)); radius: 12; color: "#708090" }
                        Text { anchors.top: parent.top; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: "CPU"; color: "#8892b0"; font.pixelSize: 10; font.bold: true }
                        Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: root.cpuUsage + "%"; color: "#ffffff"; font.pixelSize: 12; font.bold: true }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 12; color: "#1e232d"
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.height * 0.45; radius: 12; color: "#8892b0" }
                        Text { anchors.top: parent.top; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: "RAM"; color: "#8892b0"; font.pixelSize: 10; font.bold: true }
                        Text { anchors.bottom: parent.bottom; anchors.bottomMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: root.ramUsage; color: "#ffffff"; font.pixelSize: 12; font.bold: true }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 12; color: "#1e232d"
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.height * 0.55; radius: 12; color: "#a9b7c6" }
                        Text { anchors.top: parent.top; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; text: "TEMP"; color: "#8892b0"; font.pixelSize: 10; font.bold: true }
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
                        color: "transparent"; border.color: "#eceff4"; border.width: 3
                        scale: root.unlocking ? 1.45 : 1.0
                        opacity: root.unlocking ? 0.0 : (root.authenticating ? 0.7 : 0.0)
                        Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutExpo } }
                        Behavior on opacity { NumberAnimation { duration: 350 } }
                    }

                    ClippingRectangle {
                        anchors.centerIn: parent; width: 128; height: 128; radius: 64
                        color: "#1e232d"
                        border.color: root.unlocking ? "#ffffff" : (root.authError ? "#bf616a" : "#708090")
                        border.width: root.unlocking ? 3 : 2
                        Image { anchors.fill: parent; source: "file:///home/glebkudr/.config/quickshell/avatar.jpg"; fillMode: Image.PreserveAspectCrop }
                    }
                }

                Column {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "glebkudr@Honorbook"; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; font.bold: true }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: hudGrid.isLockMode ? root.statusText : "ТАКТИЧЕСКИЙ HUD // АКТИВЕН"
                        color: root.authError ? "#bf616a" : (root.unlocking ? "#eceff4" : "#8892b0")
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true
                    }
                }

                Rectangle {
                    id: passBox
                    visible: hudGrid.isLockMode
                    Layout.alignment: Qt.AlignHCenter
                    width: 268; height: 46; radius: 13
                    color: "#1e232d"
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
                    border.color: "#44708090"; border.width: 1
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
                    Text { text: "УВЕДОМЛЕНИЯ (" + notifHistory.count + ")"; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true; Layout.fillWidth: true }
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
                    Layout.fillWidth: true; Layout.preferredHeight: 92; radius: 14; color: "#1e232d"
                    Column {
                        anchors.centerIn: parent; spacing: 4
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Honorbook // Niri"; color: "#d8dee9"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 12 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Новых уведомлений нет"; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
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
                        color: "#1e232d"
                        Column {
                            anchors.fill: parent; anchors.margins: 8; spacing: 2
                            RowLayout {
                                width: parent.width
                                Text { text: model.summary; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                                Text { text: model.timeStr; color: "#708090"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9 }
                            }
                            Text { width: parent.width; text: model.body !== "" ? model.body : model.appName; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; elide: Text.ElideRight }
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
                    border.color: "#44708090"; border.width: 1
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
                        border.color: "#44708090"; border.width: 1
                        Text { anchors.centerIn: parent; text: "♫"; color: "#708090"; font.pixelSize: 28; visible: cCov.source == "" }
                        Image { id: cCov; anchors.fill: parent; source: (playerCard.player && playerCard.player.trackArtUrl) ? playerCard.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; cache: false; visible: source != "" }
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 4
                        MarqueeText { width: parent.width; text: playerCard.player ? (playerCard.player.trackTitle || "Нет трека") : "Нет музыки"; color: "#eceff4"; fontSize: 13; bold: true; centerWhenShort: false }
                        Text { width: parent.width; text: playerCard.player ? (playerCard.player.trackArtist || "Неизвестный автор") : "Нажмите для плеера"; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; elide: Text.ElideRight }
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
                        border.color: "#66708090"; border.width: 1
                        Text { anchors.centerIn: parent; text: "♫"; color: "#708090"; font.pixelSize: 36; visible: bCov.source == "" }
                        Image { id: bCov; anchors.fill: parent; source: (playerCard.player && playerCard.player.trackArtUrl) ? playerCard.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; cache: false; visible: source != "" }
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 2
                        MarqueeText { width: parent.width; text: playerCard.player ? (playerCard.player.trackTitle || "Нет трека") : "Нет музыки"; color: "#eceff4"; fontSize: 13; bold: true; centerWhenShort: true }
                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: playerCard.player ? (playerCard.player.trackArtist || "") : ""; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; elide: Text.ElideRight }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Rectangle {
                            id: cardSeekBar
                            Layout.fillWidth: true
                            height: 6; radius: 3; color: "#14171d"
                            property real progress: (playerCard.player && playerCard.player.length > 0) ? Math.min(1.0, Math.max(0.0, playerCard.player.position / playerCard.player.length)) : 0

                            Rectangle { width: cardSeekBar.width * cardSeekBar.progress; height: parent.height; radius: 3; color: "#a9b7c6" }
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
                            Text { text: playerCard.player ? root.formatSec(playerCard.player.position) : "00:00"; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                            Item { Layout.fillWidth: true }
                            Text { text: playerCard.player ? root.formatSec(playerCard.player.length) : "00:00"; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 24
                        Text { text: "⏮"; color: "#eceff4"; font.pixelSize: 18; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (playerCard.player) playerCard.player.previous() } }
                        Rectangle {
                            width: 36; height: 36; radius: 18; color: "#708090"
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
                    border.color: "#708090"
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
                            Text { text: model.appName; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                        }
                        Text {
                            width: parent.width
                            text: model.body !== "" ? model.body : "Новое системное сообщение"
                            color: "#a9b7c6"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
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
                        color: "#a9b7c6"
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
