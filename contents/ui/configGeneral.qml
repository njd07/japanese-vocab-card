import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: configPage

    property alias cfg_intervalSeconds: intervalSpin.value
    property alias cfg_fontSize: fontSizeSpin.value
    property alias cfg_cardOpacity: opacitySlider.value
    property alias cfg_randomOrder: randomRadio.checked
    property alias cfg_showProgressBar: progressCheck.checked
    property alias cfg_quizMode: quizCheck.checked
    property alias cfg_liveBlur: liveBlurCheck.checked
    property alias cfg_isPinned: pinnedCheck.checked
    property alias cfg_pinnedOpacity: pinnedOpacitySlider.value
    property alias cfg_hideInFullScreen: fullScreenCheck.checked
    property alias cfg_clickThrough: clickThroughCheck.checked
    property alias cfg_pauseOnHover: pauseOnHoverCheck.checked
    property int cfg_pinnedOffsetX: 0
    property int cfg_pinnedOffsetY: 0

    Kirigami.FormLayout {
        anchors.fill: parent

        QQC2.SpinBox {
            id: intervalSpin
            Kirigami.FormData.label: i18n("Word change interval (seconds):")
            from: 5
            to: 3600
            stepSize: 5
        }

        QQC2.SpinBox {
            id: fontSizeSpin
            Kirigami.FormData.label: i18n("Japanese font size (px):")
            from: 18
            to: 64
            stepSize: 2
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Desktop card opacity:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.Slider {
                id: opacitySlider
                from: 0.20
                to: 1.00
                stepSize: 0.05
                Layout.preferredWidth: 160
            }
            QQC2.Label {
                text: Math.round(opacitySlider.value * 100) + "%"
                Layout.minimumWidth: 40
            }
        }

        QQC2.ButtonGroup { id: orderGroup }

        QQC2.RadioButton {
            id: randomRadio
            Kirigami.FormData.label: i18n("Word order:")
            QQC2.ButtonGroup.group: orderGroup
            text: i18n("Random (no back-to-back repeats)")
        }

        QQC2.RadioButton {
            id: sequentialRadio
            QQC2.ButtonGroup.group: orderGroup
            checked: !randomRadio.checked
            text: i18n("Sequential (in file order)")
        }

        QQC2.CheckBox {
            id: progressCheck
            Kirigami.FormData.label: i18n("Display:")
            text: i18n("Show countdown progress bar")
        }

        QQC2.CheckBox {
            id: quizCheck
            text: i18n("Quiz mode (tap card to reveal meaning)")
        }

        QQC2.CheckBox {
            id: pauseOnHoverCheck
            text: i18n("Pause timer while hovering over the card")
        }

        QQC2.CheckBox {
            id: liveBlurCheck
            Kirigami.FormData.label: i18n("Blur:")
            text: i18n("Live blur updates (for animated/video wallpapers)")
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Pinned Floating Overlay")
        }

        QQC2.CheckBox {
            id: pinnedCheck
            Kirigami.FormData.label: i18n("Pin mode:")
            text: i18n("Pin on top of all windows and all desktops")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Pinned card opacity:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.Slider {
                id: pinnedOpacitySlider
                from: 0.30
                to: 1.00
                stepSize: 0.05
                Layout.preferredWidth: 160
            }
            QQC2.Label {
                text: Math.round(pinnedOpacitySlider.value * 100) + "%"
                Layout.minimumWidth: 40
            }
        }

        QQC2.CheckBox {
            id: fullScreenCheck
            Kirigami.FormData.label: i18n("Behavior:")
            text: i18n("Hide when an app is fullscreen")
        }

        QQC2.CheckBox {
            id: clickThroughCheck
            text: i18n("Click-through (clicks pass through the pinned card)")
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.72
            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
            text: i18n("While click-through is on, Prev/Next/Pin buttons on the card are disabled. To turn it off, right-click the widget on the desktop (or enter Edit Mode) → uncheck Click-Through or open Configure.")
        }
    }
}
