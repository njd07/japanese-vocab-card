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
            Kirigami.FormData.label: i18n("Card opacity:")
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
            id: liveBlurCheck
            Kirigami.FormData.label: i18n("Blur:")
            text: i18n("Live blur updates (for animated/video wallpapers)")
        }
    }
}
