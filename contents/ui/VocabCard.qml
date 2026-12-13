import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Shared frosted-glass vocabulary card used by both the desktop widget and the
// pinned floating overlay window.
Item {
    id: card

    required property var controller
    property bool isPinnedOverlay: false
    property bool interactiveButtons: true
    property bool dragging: false
    readonly property bool showMeaning: card.controller.meaningRevealed || (card.isPinnedOverlay && card.controller.clickThrough)
    readonly property var examplesList: (card.controller.currentWord && card.controller.currentWord.examples) ? card.controller.currentWord.examples : []
    readonly property bool hasExamples: examplesList.length > 0

    function scrollExamples(deltaY) {
        if (!card.controller.examplesOpen) return
        const nextY = examplesView.contentY - deltaY * 0.4
        const maxY = Math.max(0, examplesView.contentHeight - examplesView.height)
        examplesView.contentY = Math.max(0, Math.min(maxY, nextY))
    }

    FrostedGlass {
        id: glassBg
        anchors.fill: parent
        radius: 28
        cardOpacity: card.isPinnedOverlay ? card.controller.pinnedOpacity : card.controller.cardOpacity
        liveBlur: card.controller.liveBlur
        disableWallpaperBlur: card.isPinnedOverlay
    }

    // Subtle visual ring + hint while holding & dragging the pinned card
    Rectangle {
        anchors.fill: parent
        radius: 28
        color: Qt.rgba(1, 1, 1, 0.08)
        border.width: card.dragging ? 2 : 0
        border.color: Qt.rgba(1, 1, 1, 0.65)
        visible: card.dragging

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 8
            implicitWidth: dragHint.implicitWidth + 16
            implicitHeight: 20
            radius: 10
            color: Qt.rgba(0, 0, 0, 0.55)
            Text {
                id: dragHint
                anchors.centerIn: parent
                text: i18n("Release to place")
                color: "#FFFFFF"
                font.pixelSize: 11
            }
        }
    }

    // Desktop hover-to-pause tracker
    HoverHandler {
        enabled: !card.isPinnedOverlay
        onHoveredChanged: card.controller.hoverPaused = hovered
    }

    // Top-left Pause / Resume button
    Rectangle {
        id: pauseBtn
        z: 12
        visible: card.interactiveButtons && !card.controller.examplesOpen
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 10
        anchors.leftMargin: 12
        width: 26
        height: 26
        radius: 13
        color: card.controller.userPaused
               ? Qt.rgba(1, 1, 1, pauseMouse.containsMouse ? 0.34 : 0.22)
               : Qt.rgba(1, 1, 1, pauseMouse.containsMouse ? 0.22 : 0.06)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, card.controller.userPaused ? 0.45 : (pauseMouse.containsMouse ? 0.35 : 0.14))

        Behavior on color { ColorAnimation { duration: 140 } }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 13
            height: 13
            source: card.controller.userPaused ? "media-playback-start" : "media-playback-pause"
            isMask: true
            color: Qt.rgba(1, 1, 1, card.controller.userPaused ? 0.96 : (pauseMouse.containsMouse ? 0.90 : 0.60))
        }

        MouseArea {
            id: pauseMouse
            anchors.fill: parent
            enabled: !card.isPinnedOverlay && card.interactiveButtons && !card.controller.examplesOpen
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.controller.togglePause()
        }
    }

    // Top-right Pin toggle (or Close button when examples are open)
    Rectangle {
        id: pinBtn
        z: 12
        visible: card.interactiveButtons
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 10
        anchors.rightMargin: 12
        width: 26
        height: 26
        radius: 13
        color: (card.controller.isPinned && !card.controller.examplesOpen)
               ? Qt.rgba(1, 1, 1, pinMouse.containsMouse ? 0.34 : 0.22)
               : Qt.rgba(1, 1, 1, pinMouse.containsMouse ? 0.22 : 0.06)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, (card.controller.isPinned && !card.controller.examplesOpen) ? 0.45 : (pinMouse.containsMouse ? 0.35 : 0.14))

        Behavior on color { ColorAnimation { duration: 140 } }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 14
            height: 14
            source: card.controller.examplesOpen ? "window-close" : "window-pin"
            isMask: true
            color: Qt.rgba(1, 1, 1, (card.controller.isPinned || card.controller.examplesOpen) ? 0.96 : (pinMouse.containsMouse ? 0.90 : 0.60))
        }

        MouseArea {
            id: pinMouse
            anchors.fill: parent
            enabled: !card.isPinnedOverlay && card.interactiveButtons
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (card.controller.examplesOpen) {
                    card.controller.examplesOpen = false
                } else {
                    card.controller.togglePin()
                }
            }
        }
    }

    // Desktop tap handler: reveal meaning (quiz mode) or open examples
    MouseArea {
        anchors.fill: parent
        z: 1
        enabled: !card.isPinnedOverlay && !card.controller.examplesOpen
        acceptedButtons: Qt.LeftButton
        cursorShape: (card.controller.quizMode || card.hasExamples) ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (card.controller.quizMode && !card.controller.meaningRevealed) {
                card.controller.meaningRevealed = true
            } else if (card.hasExamples) {
                card.controller.examplesOpen = true
            }
        }
    }

    // ── Normal Flashcard View ───────────────────────────────────────────────
    RowLayout {
        z: 2
        visible: !card.controller.examplesOpen
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.topMargin: 14
        anchors.bottomMargin: card.controller.showProgressBar ? 18 : 14
        spacing: 4

        // Previous button
        Rectangle {
            id: prevBtn
            z: 10
            visible: card.interactiveButtons
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            Layout.alignment: Qt.AlignVCenter
            radius: 15
            color: prevMouse.containsMouse
                   ? Qt.rgba(1, 1, 1, 0.22)
                   : Qt.rgba(1, 1, 1, 0.06)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, prevMouse.containsMouse ? 0.35 : 0.12)

            Behavior on color { ColorAnimation { duration: 140 } }

            Text {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -1
                text: "‹"
                color: Qt.rgba(1, 1, 1, prevMouse.containsMouse ? 0.95 : 0.65)
                font.pixelSize: 20
                font.weight: Font.Medium
            }

            MouseArea {
                id: prevMouse
                anchors.fill: parent
                enabled: !card.isPinnedOverlay && card.interactiveButtons
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onClicked: card.controller.goPrev()
            }
        }

        // Center vocabulary card text
        ColumnLayout {
            id: wordColumn
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 3
            opacity: card.controller.textOpacity

            Item { Layout.fillHeight: true }

            Text {
                Layout.fillWidth: true
                text: card.controller.currentWord.jp
                color: "#FFFFFF"
                font.family: "Noto Sans CJK JP"
                font.pixelSize: card.controller.jpFontSize
                minimumPixelSize: Math.max(16, Math.round(card.controller.jpFontSize * 0.48))
                fontSizeMode: Text.HorizontalFit
                font.weight: Font.Medium
                horizontalAlignment: Text.AlignHCenter
                maximumLineCount: 1
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: card.controller.currentWord.romaji
                color: Qt.rgba(1.0, 1.0, 1.0, 0.78)
                font.pixelSize: Math.max(12, Math.round(card.controller.jpFontSize * 0.42))
                minimumPixelSize: 10
                fontSizeMode: Text.HorizontalFit
                font.letterSpacing: 0.4
                horizontalAlignment: Text.AlignHCenter
                maximumLineCount: 1
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: 2
                text: card.showMeaning ? card.controller.currentWord.meaning : i18n("Tap to reveal")
                color: card.showMeaning
                       ? Qt.rgba(1.0, 1.0, 1.0, 0.92)
                       : Qt.rgba(1.0, 1.0, 1.0, 0.50)
                font.pixelSize: Math.max(12, Math.round(card.controller.jpFontSize * 0.44))
                font.italic: !card.showMeaning
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            // Subtle examples hint pill when examples exist
            Rectangle {
                visible: card.hasExamples && card.interactiveButtons
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                implicitWidth: exHintLabel.implicitWidth + 16
                implicitHeight: 20
                radius: 10
                color: Qt.rgba(1, 1, 1, 0.12)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.20)

                Text {
                    id: exHintLabel
                    anchors.centerIn: parent
                    text: i18n("Examples (%1) ▾", card.examplesList.length)
                    color: Qt.rgba(1, 1, 1, 0.80)
                    font.pixelSize: 11
                }
            }

            Item { Layout.fillHeight: true }
        }

        // Next button
        Rectangle {
            id: nextBtn
            z: 10
            visible: card.interactiveButtons
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            Layout.alignment: Qt.AlignVCenter
            radius: 15
            color: nextMouse.containsMouse
                   ? Qt.rgba(1, 1, 1, 0.22)
                   : Qt.rgba(1, 1, 1, 0.06)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, nextMouse.containsMouse ? 0.35 : 0.12)

            Behavior on color { ColorAnimation { duration: 140 } }

            Text {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 1
                text: "›"
                color: Qt.rgba(1, 1, 1, nextMouse.containsMouse ? 0.95 : 0.65)
                font.pixelSize: 20
                font.weight: Font.Medium
            }

            MouseArea {
                id: nextMouse
                anchors.fill: parent
                enabled: !card.isPinnedOverlay && card.interactiveButtons
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onClicked: card.controller.goNext()
            }
        }
    }

    // ── Examples View (when clicked) ────────────────────────────────────────
    ColumnLayout {
        z: 3
        visible: card.controller.examplesOpen
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: 12
        anchors.bottomMargin: card.controller.showProgressBar ? 18 : 12
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Layout.rightMargin: 30 // space for top-right close button
            spacing: 8

            Text {
                text: card.controller.currentWord.jp
                color: "#FFFFFF"
                font.family: "Noto Sans CJK JP"
                font.pixelSize: 18
                font.weight: Font.Medium
            }
            Text {
                Layout.fillWidth: true
                text: "— " + card.controller.currentWord.meaning
                color: Qt.rgba(1, 1, 1, 0.72)
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }

        ListView {
            id: examplesView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: card.examplesList

            delegate: Rectangle {
                required property string modelData
                required property int index
                width: examplesView.width
                implicitHeight: exText.implicitHeight + 10
                radius: 10
                color: Qt.rgba(1, 1, 1, 0.08)

                Text {
                    id: exText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 8
                    text: (index + 1) + ". " + modelData
                    color: Qt.rgba(1, 1, 1, 0.92)
                    font.family: "Noto Sans CJK JP"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    // Tiny progress bar at the bottom of the card
    Rectangle {
        id: progressTrack
        visible: card.controller.showProgressBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 34
        anchors.rightMargin: 34
        anchors.bottomMargin: 10
        height: 2.5
        radius: 1.25
        color: Qt.rgba(1, 1, 1, 0.16)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(0, parent.width * card.controller.progressFraction)
            radius: parent.radius
            color: card.controller.isPaused
                   ? Qt.rgba(1, 0.85, 0.45, 0.75)
                   : Qt.rgba(1, 1, 1, 0.72)

            Behavior on width {
                NumberAnimation { duration: 220; easing.type: Easing.Linear }
            }
        }
    }
}
