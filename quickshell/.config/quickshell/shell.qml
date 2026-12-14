import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Services.Mpris

ShellRoot {
    id: root
    property bool locked: false
    property bool unlocking: false
    property bool authError: false
    property string passwordText: ""
    property string statusText: "СИСТЕМА ЗАБЛОКИРОВАНА"
    property bool authenticating: false
    property int cpuUsage: 0
    property string ramUsage: "0.0G"
    property string cpuTemp: "45°"
    property string weatherTemp: "--°"
    property string weatherDesc: "Загрузка..."
    property string weatherIcon: "☁"

    function getWeatherIcon(desc) {
        let d = desc.toLowerCase()
        if (d.includes("гроз")) return "  "
        if (d.includes("снег") || d.includes("метел") || d.includes("снегопад") || d.includes("крупа")) return "  "
        if (d.includes("ливень") || d.includes("сильный дождь")) return "  "
        if (d.includes("дожд") || d.includes("морос")) return "  "
        if (d.includes("туман") || d.includes("дымка") || d.includes("мгла")) return "  "
        if (d.includes("переменн") || d.includes("малооблач")) return "  "
        if (d.includes("облач") || d.includes("пасмурн")) return "  "
        if (d.includes("ясн") || d.includes("солнеч")) return "  "
        return "  "
    }

    Timer {
        id: unlockAnimTimer
        interval: 420
        onTriggered: { root.locked = false; root.unlocking = false }
    }

    IpcHandler {
        target: "shell"
        function lock() {
            root.passwordText = ""; root.authError = false; root.unlocking = false
            root.statusText = "СИСТЕМА ЗАБЛОКИРОВАНА"; root.locked = true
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
        id: coverDownloader
        property string targetUrl: ""
        command: ["curl", "-skL", coverDownloader.targetUrl, "-o", "/tmp/qs_cover.jpg"]
        onExited: (code) => {
            if (code === 0) root.coverPath = "file:///tmp/qs_cover.jpg?" + Date.now()
        }
    }

    Process {
        id: weatherProc
        command: ["python3", "/home/glebkudr/.config/quickshell/weather.py"]
        stdout: SplitParser {
            onRead: (data) => {
                let parts = data.trim().split("|")
                if (parts.length >= 2) {
                    root.weatherTemp = parts[0]
                    let code = parseInt(parts[1])
                    if (code === 0) { root.weatherDesc = "Ясно"; root.weatherIcon = "☀" }
                    else if (code <= 3) { root.weatherDesc = "Облачно"; root.weatherIcon = "⛅" }
                    else if (code === 45 || code === 48) { root.weatherDesc = "Туман"; root.weatherIcon = "🌫" }
                    else if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) { root.weatherDesc = "Дождь"; root.weatherIcon = "🌧" }
                    else if ((code >= 71 && code <= 77) || code === 85 || code === 86) { root.weatherDesc = "Снег"; root.weatherIcon = "❄" }
                    else if (code >= 95) { root.weatherDesc = "Гроза"; root.weatherIcon = "⛈" }
                    else { root.weatherDesc = "Пасмурно"; root.weatherIcon = "☁" }
                }
            }
        }
    }

    Timer { interval: 3000; running: root.locked; repeat: true; triggeredOnStart: true; onTriggered: sysMon.running = true }
    Timer { interval: 1800000; running: true; repeat: true; triggeredOnStart: true; onTriggered: weatherProc.running = true }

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

                Image {
                    id: bgImg
                    anchors.fill: parent
                    source: "file:///home/glebkudr/Pictures/wallpapers/mecha.jpg"
                    fillMode: Image.PreserveAspectCrop
                    visible: false
                }
                MultiEffect {
                    anchors.fill: bgImg
                    source: bgImg
                    blurEnabled: true
                    blurMax: 48
                    blur: 0.85
                    brightness: -0.25
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 54
                    spacing: 4

                    Text {
                        id: bigClock
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: "#eceff4"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 68
                        font.bold: true
                        text: Qt.formatTime(new Date(), "HH:mm")
                        Timer { interval: 1000; running: true; repeat: true; onTriggered: bigClock.text = Qt.formatTime(new Date(), "HH:mm") }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: "#8892b0"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        text: Qt.formatDate(new Date(), "dddd, d MMMM").toUpperCase()
                    }
                }

                RowLayout {
                    id: cardsRow
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 40
                    spacing: 20
                    scale: root.unlocking ? 0.82 : (lockRootRect.shown ? 1.0 : 0.90)
                    Behavior on scale {
                        NumberAnimation {
                            duration: root.unlocking ? 380 : 340
                            easing.type: root.unlocking ? Easing.InBack : Easing.OutBack
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 270
                        Layout.preferredHeight: 330
                        radius: 20
                        color: "#cc161a22"
                        border.color: "#44708090"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12
                                Text {
                                    text: root.weatherIcon
                                    color: "#a9b7c6"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 36
                                }
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    RowLayout {
                                        spacing: 8
                                        Text { text: root.weatherTemp; color: "#eceff4"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 26; font.bold: true }
                                        Text { text: "Москва"; color: "#d8dee9"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 13 }
                                    }
                                    Text { text: root.weatherDesc; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                                }
                            }

                            Rectangle { Layout.fillWidth: true; height: 1; color: "#33708090" }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 12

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

                    Rectangle {
                        Layout.preferredWidth: 340
                        Layout.preferredHeight: 330
                        radius: 20
                        color: "#dd161a22"
                        border.color: root.unlocking ? "#a9b7c6" : "#66708090"
                        border.width: 1

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 14

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                width: 140; height: 140

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 128; height: 128; radius: 64
                                    color: "transparent"
                                    border.color: "#eceff4"
                                    border.width: 3
                                    scale: root.unlocking ? 1.45 : 1.0
                                    opacity: root.unlocking ? 0.0 : (root.authenticating ? 0.7 : 0.0)
                                    Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutExpo } }
                                    Behavior on opacity { NumberAnimation { duration: 350 } }
                                }

                                ClippingRectangle {
                                    anchors.centerIn: parent
                                    width: 128; height: 128
                                    radius: 64
                                    color: "#1e232d"
                                    border.color: root.unlocking ? "#ffffff" : (root.authError ? "#bf616a" : "#708090")
                                    border.width: root.unlocking ? 3 : 2
                                    Behavior on border.color { ColorAnimation { duration: 200 } }

                                    Image {
                                        anchors.fill: parent
                                        source: "file:///home/glebkudr/.config/quickshell/avatar.jpg"
                                        fillMode: Image.PreserveAspectCrop
                                    }
                                }
                            }

                            Column {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 4
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "glebkudr"
                                    color: "#eceff4"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 15
                                    font.bold: true
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root.statusText
                                    color: root.authError ? "#bf616a" : (root.unlocking ? "#eceff4" : "#8892b0")
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }

                            Rectangle {
                                id: passBox
                                Layout.alignment: Qt.AlignHCenter
                                width: 260; height: 42
                                radius: 12
                                color: "#1e232d"
                                border.color: root.authError ? "#bf616a" : (root.unlocking ? "#eceff4" : (passInput.activeFocus ? "#a9b7c6" : "#44708090"))
                                border.width: 1

                                transform: Translate { id: shakeTx; x: 0 }
                                SequentialAnimation {
                                    id: shakeAnim
                                    NumberAnimation { target: shakeTx; property: "x"; to: -10; duration: 45 }
                                    NumberAnimation { target: shakeTx; property: "x"; to: 10; duration: 45 }
                                    NumberAnimation { target: shakeTx; property: "x"; to: -7; duration: 45 }
                                    NumberAnimation { target: shakeTx; property: "x"; to: 7; duration: 45 }
                                    NumberAnimation { target: shakeTx; property: "x"; to: 0; duration: 45 }
                                }

                                Connections {
                                    target: root
                                    function onAuthErrorChanged() {
                                        if (root.authError) shakeAnim.restart()
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 8

                                    TextInput {
                                        id: passInput
                                        Layout.fillWidth: true
                                        color: "#ffffff"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 14
                                        echoMode: TextInput.Password
                                        passwordCharacter: "•"
                                        focus: true
                                        text: root.passwordText
                                        onTextChanged: root.passwordText = text
                                        onAccepted: {
                                            if (!root.authenticating && text.length > 0) {
                                                root.authenticating = true
                                                root.authError = false
                                                root.statusText = "ИДЕНТИФИКАЦИЯ..."
                                                pam.start()
                                            }
                                        }
                                    }

                                    Rectangle {
                                        width: 28; height: 28; radius: 8
                                        color: "#708090"
                                        Text { anchors.centerIn: parent; text: "❯"; color: "#ffffff"; font.bold: true }
                                        MouseArea { anchors.fill: parent; onClicked: passInput.accepted() }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 270
                        Layout.preferredHeight: 330
                        radius: 20
                        color: "#cc161a22"
                        border.color: "#44708090"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 14

                            Text { text: "УВЕДОМЛЕНИЯ"; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }

                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 85; radius: 12; color: "#1e232d"
                                Column {
                                    anchors.centerIn: parent; spacing: 4
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Honorbook // Niri"; color: "#d8dee9"; font.family: "JetBrainsMono Nerd Font"; font.bold: true; font.pixelSize: 12 }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Система защищена"; color: "#8892b0"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                                }
                            }

                            Item { Layout.fillHeight: true }

                            Rectangle {
                                id: playerCard
                                Layout.fillWidth: true
                                Layout.preferredHeight: 116
                                radius: 14
                                color: "#1e232d"
                                property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10

                                        ClippingRectangle {
                                            width: 54; height: 54
                                            radius: 10
                                            color: "#161a22"
                                            border.color: "#44708090"
                                            border.width: 1

                                            Text {
                                                anchors.centerIn: parent
                                                text: "♫"
                                                color: "#708090"
                                                font.pixelSize: 22
                                                visible: coverImg.status !== Image.Ready
                                            }

                                            Image {
                                                id: coverImg
                                                anchors.fill: parent
                                                source: (playerCard.player && playerCard.player.trackArtUrl) ? playerCard.player.trackArtUrl : ""
                                                fillMode: Image.PreserveAspectCrop
                                                cache: false
                                                visible: status === Image.Ready
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 3
                                            Text {
                                                Layout.fillWidth: true
                                                text: playerCard.player ? (playerCard.player.trackTitle || "Нет трека") : "Плеер не активен"
                                                color: "#eceff4"
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.bold: true
                                                font.pixelSize: 12
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: playerCard.player ? (playerCard.player.trackArtist || "Неизвестный автор") : "Включите музыку"
                                                color: "#8892b0"
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.alignment: Qt.AlignHCenter
                                        spacing: 24
                                        Text { text: "⏮"; color: "#d8dee9"; font.pixelSize: 16; MouseArea { anchors.fill: parent; onClicked: if (playerCard.player) playerCard.player.previous() } }
                                        Text { text: (playerCard.player && playerCard.player.isPlaying) ? "⏸" : "▶"; color: "#ffffff"; font.pixelSize: 18; MouseArea { anchors.fill: parent; onClicked: if (playerCard.player) playerCard.player.togglePlaying() } }
                                        Text { text: "⏭"; color: "#d8dee9"; font.pixelSize: 16; MouseArea { anchors.fill: parent; onClicked: if (playerCard.player) playerCard.player.next() } }
                                    }
                                }
                            }
                            }
                        }
                    }
                }
            }
        }
    }

