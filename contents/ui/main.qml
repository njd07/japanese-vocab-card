import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    implicitWidth: 310
    implicitHeight: 170
    Layout.minimumWidth: 220
    Layout.minimumHeight: 130

    // Configuration bindings
    readonly property int intervalSec: Math.max(5, Plasmoid.configuration.intervalSeconds || 60)
    readonly property int jpFontSize: Math.max(18, Plasmoid.configuration.fontSize || 34)
    readonly property real cardOpacity: Plasmoid.configuration.cardOpacity !== undefined ? Plasmoid.configuration.cardOpacity : 0.78
    readonly property bool randomOrder: Plasmoid.configuration.randomOrder !== undefined ? Plasmoid.configuration.randomOrder : true
    readonly property bool showProgressBar: Plasmoid.configuration.showProgressBar !== undefined ? Plasmoid.configuration.showProgressBar : true
    readonly property bool quizMode: Plasmoid.configuration.quizMode === true
    readonly property bool liveBlur: Plasmoid.configuration.liveBlur === true

    // State
    property var currentWord: ({ jp: "読み込み中…", romaji: "yomikomichuu", meaning: "Loading ~/jp-vocab.txt…" })
    property var pendingWord: null
    property var history: []
    property int historyIndex: -1
    property int seqIndex: -1
    property string pendingAction: "next" // "next" | "prev" | "init"
    property int _reqSeq: 0
    property bool meaningRevealed: !quizMode
    property real textOpacity: 1.0
    property real progressFraction: 0.0
    property real lastTickMs: Date.now()

    readonly property string bundledVocabPath: Qt.resolvedUrl("../data/jp-vocab.txt").toString().replace(/^file:\/\//, "")

    onQuizModeChanged: {
        meaningRevealed = !quizMode
    }

    onIntervalSecChanged: {
        lastTickMs = Date.now()
        progressFraction = 0.0
    }

    function parseVocab(rawText) {
        const list = []
        const lines = rawText.split(/\r?\n/)
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (line.length === 0 || line.charAt(0) === "#") continue
            const parts = line.split("|")
            if (parts.length < 3) continue
            const jp = parts[0].trim()
            const romaji = parts[1].trim()
            const meaning = parts.slice(2).join("|").trim()
            if (jp.length > 0) {
                list.push({ jp: jp, romaji: romaji, meaning: meaning })
            }
        }
        return list
    }

    function pickFromList(words) {
        if (!words || words.length === 0) {
            return { jp: "ファイル空", romaji: "fairu kara", meaning: "Add words to ~/jp-vocab.txt" }
        }
        if (words.length === 1) {
            seqIndex = 0
            return words[0]
        }

        if (!randomOrder) {
            seqIndex = (seqIndex + 1) % words.length
            return words[seqIndex]
        }

        // Random without repeating the currently shown word twice in a row.
        let candidate = words[Math.floor(Math.random() * words.length)]
        let guard = 0
        while (candidate.jp === currentWord.jp && guard < 12) {
            candidate = words[Math.floor(Math.random() * words.length)]
            guard++
        }
        return candidate
    }

    function transitionTo(wordObj) {
        pendingWord = wordObj
        fadeAnim.restart()
        lastTickMs = Date.now()
        progressFraction = 0.0
    }

    function handleVocabOutput(stdout) {
        const words = parseVocab(stdout)
        const chosen = pickFromList(words)

        if (pendingAction === "init") {
            history = [chosen]
            historyIndex = 0
            currentWord = chosen
            meaningRevealed = !quizMode
            lastTickMs = Date.now()
            progressFraction = 0.0
            return
        }

        // Trim any forward history if we navigated back and then picked a new word
        if (historyIndex < history.length - 1) {
            history = history.slice(0, historyIndex + 1)
        }
        history.push(chosen)
        if (history.length > 50) {
            history.shift()
        }
        historyIndex = history.length - 1
        transitionTo(chosen)
    }

    function requestNewWord(action) {
        pendingAction = action || "next"
        _reqSeq++
        const cmd = "sh -c 'if [ -f \"$HOME/jp-vocab.txt\" ]; then cat \"$HOME/jp-vocab.txt\"; elif [ -f \"" + bundledVocabPath + "\" ]; then cat \"" + bundledVocabPath + "\"; fi' # " + _reqSeq
        vocabSource.connectSource(cmd)
    }

    function goNext() {
        if (historyIndex >= 0 && historyIndex < history.length - 1) {
            historyIndex++
            transitionTo(history[historyIndex])
        } else {
            requestNewWord("next")
        }
    }

    function goPrev() {
        if (historyIndex > 0) {
            historyIndex--
            transitionTo(history[historyIndex])
        } else {
            // If at the beginning of history, fetch another word so Prev is still responsive
            requestNewWord("next")
        }
    }

    Plasma5Support.DataSource {
        id: vocabSource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            const stdout = data["stdout"] || ""
            disconnectSource(sourceName)
            root.handleVocabOutput(stdout)
        }
    }

    // Single source of truth for both the progress bar and automatic word advance.
    Timer {
        id: tickTimer
        interval: 250
        repeat: true
        running: true
        onTriggered: {
            const totalMs = root.intervalSec * 1000
            const elapsed = Date.now() - root.lastTickMs
            root.progressFraction = Math.min(1.0, Math.max(0.0, elapsed / totalMs))
            if (elapsed >= totalMs && !fadeAnim.running) {
                root.lastTickMs = Date.now()
                root.progressFraction = 0.0
                root.goNext()
            }
        }
    }

    // Fade out -> swap word -> fade in (on root so transitionTo() can always access it)
    SequentialAnimation {
        id: fadeAnim
        NumberAnimation {
            target: root
            property: "textOpacity"
            to: 0.0
            duration: 180
            easing.type: Easing.OutCubic
        }
        ScriptAction {
            script: {
                if (root.pendingWord) {
                    root.currentWord = root.pendingWord
                    root.pendingWord = null
                }
                root.meaningRevealed = !root.quizMode
            }
        }
        NumberAnimation {
            target: root
            property: "textOpacity"
            to: 1.0
            duration: 240
            easing.type: Easing.InOutCubic
        }
    }

    Component.onCompleted: {
        requestNewWord("init")
    }

    fullRepresentation: Item {
        id: cardRoot
        implicitWidth: root.implicitWidth
        implicitHeight: root.implicitHeight

        FrostedGlass {
            id: glassBg
            anchors.fill: parent
            radius: 28
            cardOpacity: root.cardOpacity
            liveBlur: root.liveBlur
        }

        // Tap card body in quiz mode to reveal/hide meaning (sits below RowLayout buttons)
        MouseArea {
            anchors.fill: parent
            z: 1
            enabled: root.quizMode
            acceptedButtons: Qt.LeftButton
            cursorShape: root.quizMode ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.meaningRevealed = !root.meaningRevealed
        }

        // Main content row: Prev button | Word column | Next button
        RowLayout {
            z: 2
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.topMargin: 14
            anchors.bottomMargin: root.showProgressBar ? 18 : 14
            spacing: 4

            // Previous button
            Rectangle {
                id: prevBtn
                z: 10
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
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goPrev()
                }
            }

            // Center vocabulary card text
            ColumnLayout {
                id: wordColumn
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 4
                opacity: root.textOpacity

                Item { Layout.fillHeight: true }

                Text {
                    Layout.fillWidth: true
                    text: root.currentWord.jp
                    color: "#FFFFFF"
                    font.family: "Noto Sans CJK JP"
                    font.pixelSize: root.jpFontSize
                    font.weight: Font.Medium
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    maximumLineCount: 2
                }

                Text {
                    Layout.fillWidth: true
                    text: root.currentWord.romaji
                    color: Qt.rgba(1.0, 1.0, 1.0, 0.78)
                    font.pixelSize: Math.max(12, Math.round(root.jpFontSize * 0.42))
                    font.letterSpacing: 0.4
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    text: root.meaningRevealed ? root.currentWord.meaning : i18n("Tap to reveal")
                    color: root.meaningRevealed
                           ? Qt.rgba(1.0, 1.0, 1.0, 0.92)
                           : Qt.rgba(1.0, 1.0, 1.0, 0.50)
                    font.pixelSize: Math.max(12, Math.round(root.jpFontSize * 0.44))
                    font.italic: !root.meaningRevealed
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
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goNext()
                }
            }
        }

        // Tiny progress bar at the bottom of the card
        Rectangle {
            id: progressTrack
            visible: root.showProgressBar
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
                width: Math.max(0, parent.width * root.progressFraction)
                radius: parent.radius
                color: Qt.rgba(1, 1, 1, 0.72)

                Behavior on width {
                    NumberAnimation { duration: 220; easing.type: Easing.Linear }
                }
            }
        }
    }
}
