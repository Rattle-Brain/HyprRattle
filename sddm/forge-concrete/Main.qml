// CONCRETE — SDDM login screen.
// A frosted glass column runs the full height of the screen, centred on the
// factory wallpaper. In it: clock, the user about to log in (picture + name),
// the password field exactly as hyprlock draws it, and session / power at the
// foot. Palette follows the concrete Hyprland profile.
import QtQuick
import QtQuick.Effects

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#11171a"

    readonly property color fg:    "#d3e0e3"
    readonly property color dim:   "#6b7d83"
    readonly property color teal:  "#43a092"
    readonly property color oxide: "#d08770"
    readonly property color amber: "#ebcb8b"
    readonly property color check: "#72aebf"
    readonly property string font: config.font || "JetBrains Mono"
    readonly property string icons: "Symbols Nerd Font"

    // SDDM opens one window per monitor; only the primary one gets the form
    readonly property bool primary: typeof primaryScreen === "undefined" || primaryScreen

    property int userIndex: Math.max(0, userModel.lastIndex)
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    property int attempts: 0
    property bool failed: false
    property bool busy: false

    // C++ list models can't be indexed from QML: mirror the roles we need
    Repeater { id: users; model: userModel
        delegate: Item { required property string name; required property string realName
                         required property string icon } }
    Repeater { id: sessions; model: sessionModel
        delegate: Item { required property string name } }

    // (reading .count makes these re-evaluate once the repeaters fill in)
    readonly property var user: users.count > userIndex ? users.itemAt(userIndex) : null
    readonly property string userName: user ? user.name : userModel.lastUser
    readonly property string displayName: user && user.realName !== "" ? user.realName : userName
    // SDDM hands out its generic silhouette when the user has no picture
    readonly property string avatar: user && user.icon !== "" && user.icon.indexOf("/faces/.face.icon") < 0
                                     ? user.icon : ""
    readonly property string sessionName: sessions.count > sessionIndex && sessions.itemAt(sessionIndex)
                                          ? sessions.itemAt(sessionIndex).name : ""

    function cycle(i, n, step) { return n > 0 ? (i + step + n) % n : 0 }
    function nextUser(step) {
        if (users.count < 2) return
        userIndex = cycle(userIndex, users.count, step)
        password.text = ""
        failed = false
        password.forceActiveFocus()
    }
    function nextSession() { sessionIndex = cycle(sessionIndex, sessions.count, 1) }

    function login() {
        if (busy) return
        busy = true
        failed = false
        sddm.login(userName, password.text, sessionIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.failed = true
            root.attempts += 1
            password.text = ""
            password.forceActiveFocus()
        }
        function onLoginSucceeded() { root.busy = false }
    }

    // ── background: the wallpaper, sharp, slightly dimmed ─────────
    Image {
        id: wall
        anchors.fill: parent
        source: config.background || "background.png"
        fillMode: Image.PreserveAspectCrop
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: 0.2 }

    // frosted copy for the column (own Image: MultiEffects sharing a source
    // scale it wrongly; layered so it is sampled at screen size)
    Image {
        id: wall2
        anchors.fill: parent
        source: wall.source
        fillMode: Image.PreserveAspectCrop
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        id: frosted
        anchors.fill: parent
        source: wall2
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: 1.0
        visible: false
        layer.enabled: true
    }

    // ── the glass column: one uniform pane, top to bottom ─────────
    Item {
        id: column
        width: Math.round(Math.min(Math.max(parent.width * 0.36, 460), 760))
        height: parent.height
        anchors.horizontalCenter: parent.horizontalCenter

        ShaderEffectSource {
            anchors.fill: parent
            sourceItem: frosted
            sourceRect: Qt.rect(column.x, 0, column.width, column.height)
        }
        Rectangle { anchors.fill: parent; color: "#11171a"; opacity: 0.78 }
        // hairline edges
        Rectangle { width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.08) }
        Rectangle { x: parent.width - 1; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.08) }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.14)

            Text {
                id: clock
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.fg
                font.family: root.font
                font.weight: Font.Thin
                font.pixelSize: 120
                text: Qt.formatTime(new Date(), "HH:mm")
            }
            Text {
                id: dateText
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.dim
                font.family: root.font
                font.bold: true
                font.pixelSize: 14
                font.letterSpacing: 2
                text: Qt.formatDate(new Date(), "dddd dd MMMM yyyy").toUpperCase()
            }
            Timer {
                interval: 1000; running: true; repeat: true
                onTriggered: {
                    clock.text = Qt.formatTime(new Date(), "HH:mm")
                    dateText.text = Qt.formatDate(new Date(), "dddd dd MMMM yyyy").toUpperCase()
                }
            }
        }

        Column {
            visible: root.primary
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.44)

            // picture, with arrows when there is more than one user
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 300; height: 124

                Arrow { glyph: "‹"; anchors.right: ring.left; anchors.rightMargin: 26
                        onActivated: root.nextUser(-1) }
                Arrow { glyph: "›"; anchors.left: ring.right; anchors.leftMargin: 26
                        onActivated: root.nextUser(1) }

                Rectangle {
                    id: ring
                    anchors.centerIn: parent
                    width: 124; height: 124; radius: 62
                    color: "transparent"
                    border.width: 2
                    border.color: root.failed ? root.oxide : root.teal

                    Item {
                        id: face
                        anchors.centerIn: parent
                        width: 108; height: 108
                        readonly property bool hasPicture: root.avatar !== "" && picture.status === Image.Ready

                        Item {
                            id: faceSrc
                            anchors.fill: parent
                            visible: false
                            layer.enabled: true
                            Image {
                                id: picture
                                anchors.fill: parent
                                source: root.avatar
                                fillMode: Image.PreserveAspectCrop
                                sourceSize: Qt.size(216, 216)
                                visible: face.hasPicture
                            }
                            // no picture set: first letter of the user name
                            Rectangle {
                                anchors.fill: parent
                                visible: !face.hasPicture
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "#2f6f66" }
                                    GradientStop { position: 1.0; color: "#1a3b37" }
                                }
                                Text {
                                    anchors.centerIn: parent
                                    color: root.fg
                                    font.family: root.font
                                    font.pixelSize: 48
                                    text: root.userName.charAt(0).toUpperCase()
                                }
                            }
                        }
                        Item {
                            id: faceMask
                            anchors.fill: parent
                            visible: false
                            layer.enabled: true
                            Rectangle { anchors.fill: parent; radius: width / 2; color: "black" }
                        }
                        MultiEffect {
                            anchors.fill: parent
                            source: faceSrc
                            maskEnabled: true
                            maskSource: faceMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }
                    }
                }
            }

            Item { width: 1; height: 18 }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.fg
                font.family: root.font
                font.pixelSize: 22
                text: root.displayName
            }
            Item { width: 1; height: 4 }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.dim
                font.family: root.font
                font.pixelSize: 13
                // login name when a full name is shown above, then the machine
                text: [root.displayName !== root.userName ? root.userName : "",
                       sddm.hostName !== "" ? "@ " + sddm.hostName : ""].filter(Boolean).join(" ")
            }

            Item { width: 1; height: 30 }

            // password field, as hyprlock's input-field: square, 2px outline,
            // square dots that fade in, left-aligned (dots_center = false)
            Rectangle {
                id: field
                anchors.horizontalCenter: parent.horizontalCenter
                width: 320; height: 46
                color: Qt.rgba(0x11 / 255, 0x17 / 255, 0x1a / 255, 0.9)
                border.width: 2
                border.color: root.failed ? root.oxide
                            : root.busy ? root.check
                            : keyboard.capsLock ? root.amber
                            : root.teal
                Behavior on border.color { ColorAnimation { duration: 150 } }

                // takes the keystrokes; the dots below are what you see
                TextInput {
                    id: password
                    anchors.fill: parent
                    opacity: 0
                    echoMode: TextInput.Password
                    cursorVisible: false
                    focus: root.primary
                    enabled: !root.busy
                    onTextEdited: root.failed = false
                    // one model entry per character: only the dot added or
                    // removed changes, the others keep their state
                    onTextChanged: {
                        while (dotModel.count < text.length) dotModel.append({})
                        while (dotModel.count > text.length) dotModel.remove(dotModel.count - 1)
                    }
                    onAccepted: root.login()
                    Keys.onPressed: function (e) {
                        if (e.key === Qt.Key_F2) { root.nextUser(1); e.accepted = true }
                        else if (e.key === Qt.Key_F3) { root.nextSession(); e.accepted = true }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: password.forceActiveFocus() }

                Item {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    clip: true
                    Row {
                        id: dots
                        // dots_size 0.22, dots_spacing 0.6 of the field height
                        readonly property int dot: Math.round(field.height * 0.22)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(dot * 0.6)
                        // (a plain count as model would rebuild, and re-fade,
                        // every dot on each keystroke)
                        ListModel { id: dotModel }
                        Repeater {
                            model: dotModel
                            delegate: Rectangle {
                                width: dots.dot; height: dots.dot
                                color: root.fg
                                NumberAnimation on opacity { from: 0; to: 1; duration: 140 }
                            }
                        }
                    }
                }
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    visible: password.text.length === 0
                    verticalAlignment: Text.AlignVCenter
                    font.family: root.font
                    font.pixelSize: 14
                    color: root.failed ? root.oxide : root.dim
                    text: root.failed ? "ACCESS DENIED  (" + root.attempts + ")"
                        : root.busy ? "AUTHENTICATING…"
                        : "PASSWORD // " + root.userName
                }
            }

            Item { width: 1; height: 12 }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 16
                color: root.amber
                font.family: root.font
                font.pixelSize: 12
                font.letterSpacing: 1
                text: keyboard.capsLock ? "CAPS LOCK" : ""
            }
        }

        // ── foot of the column: session · power ───────────────────
        Item {
            visible: root.primary
            x: 36; width: parent.width - 72; height: 72
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                font.family: root.font
                font.pixelSize: 13
                textFormat: Text.StyledText
                color: root.dim
                text: "SESSION  <font color='" + (sessionArea.containsMouse && sessions.count > 1 ? root.teal : root.fg) + "'>"
                      + root.sessionName + "</font>" + (sessions.count > 1 ? "  ›" : "")
                MouseArea {
                    id: sessionArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: sessions.count > 1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.nextSession(); password.forceActiveFocus() }
                }
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Power { glyph: "\u{f04b2}"; shown: sddm.canSuspend;  onActivated: sddm.suspend() }
                Power { glyph: "\u{f0709}"; shown: sddm.canReboot;   onActivated: sddm.reboot() }
                Power { glyph: "\u{f0425}"; shown: sddm.canPowerOff; onActivated: sddm.powerOff() }
            }
        }
    }

    // ── small components ──────────────────────────────────────────
    component Arrow: Text {
        id: arrow
        property string glyph
        signal activated
        anchors.verticalCenter: parent.verticalCenter
        visible: users.count > 1
        color: arrowArea.containsMouse ? root.teal : root.dim
        font.family: root.font
        font.pixelSize: 30
        text: glyph
        MouseArea {
            id: arrowArea
            anchors.fill: parent
            anchors.margins: -10
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: arrow.activated()
        }
    }

    component Power: Rectangle {
        id: pw
        property string glyph
        property bool shown: true
        signal activated
        visible: shown
        width: 36; height: 36
        color: pwArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
        Text {
            anchors.centerIn: parent
            color: pwArea.containsMouse ? root.fg : root.dim
            font.family: root.icons
            font.pixelSize: 18
            text: pw.glyph
        }
        MouseArea {
            id: pwArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pw.activated()
        }
    }

    Component.onCompleted: if (root.primary) password.forceActiveFocus()
}
