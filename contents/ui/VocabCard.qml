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

    FrostedGlass {
        id: glassBg
        anchors.fill: parent
        radius: 28
        cardOpacity: card.isPinnedOverlay ? card.controller.pinnedOpacity : card.controller.cardOpacity
        liveBlur: card.controller.liveBlur
        disableWallpaperBlur: card.isPinnedOverlay
    }

    // Subtle visual ring while holding & dragging the pinned card
    Rectangle {
        anchors.fill: parent
        radius: 28
        color: "transparent"
        border.width: card.dragging ? 2 : 0
        border.color: Qt.rgba(1, 1, 1, 0.55)
        visible: card.dragging
    }

    // Small Pin toggle button in the top-right corner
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
        color: card.controller.isPinned
               ? Qt.rgba(1, 1, 1, pinMouse.containsMouse ? 0.34 : 0.22)
               : Qt.rgba(1, 1, 1, pinMouse.containsMouse ? 0.22 : 0.06)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, card.controller.isPinned ? 0.45 : (pinMouse.containsMouse ? 0.35 : 0.14))

        Behavior on color { ColorAnimation { duration: 140 } }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 14
            height: 14
            source: "window-pin"
            isMask: true
            color: Qt.rgba(1, 1, 1, card.controller.isPinned ? 0.96 : (pinMouse.containsMouse ? 0.90 : 0.60))
        }

        MouseArea {
            id: pinMouse
            anchors.fill: parent
            enabled: !card.isPinnedOverlay && card.interactiveButtons
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.controller.togglePin()
        }
    }

    // Tap card body in quiz mode (desktop widget only; pinned overlay handles clicks in clickWindow)
    MouseArea {
        anchors.fill: parent
        z: 1
        enabled: !card.isPinnedOverlay && card.controller.quizMode
        acceptedButtons: Qt.LeftButton
        cursorShape: card.controller.quizMode ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: card.controller.meaningRevealed = !card.controller.meaningRevealed
    }

    // Main content row: Prev button | Word column | Next button
    RowLayout {
        z: 2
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
            spacing: 4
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
            color: Qt.rgba(1, 1, 1, 0.72)

            Behavior on width {
                NumberAnimation { duration: 220; easing.type: Easing.Linear }
            }
        }
    }
}
