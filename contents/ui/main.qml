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

    readonly property bool isPinned: Plasmoid.configuration.isPinned === true
    readonly property int pinnedOffsetX: Plasmoid.configuration.pinnedOffsetX || 0
    readonly property int pinnedOffsetY: Plasmoid.configuration.pinnedOffsetY || 0
    readonly property real pinnedOpacity: Plasmoid.configuration.pinnedOpacity !== undefined ? Plasmoid.configuration.pinnedOpacity : 0.86
    readonly property bool hideInFullScreen: Plasmoid.configuration.hideInFullScreen !== undefined ? Plasmoid.configuration.hideInFullScreen : true
    readonly property bool clickThrough: Plasmoid.configuration.clickThrough === true

    // Right-click widget context menu actions
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Pin on Top (All Desktops)")
            icon.name: "window-pin"
            checkable: true
            checked: root.isPinned
            onTriggered: root.togglePin()
        },
        PlasmaCore.Action {
            text: i18n("Click-Through (Pinned)")
            icon.name: "input-mouse"
            checkable: true
            checked: root.clickThrough
            onTriggered: root.toggleClickThrough()
        }
    ]

    function togglePin() {
        Plasmoid.configuration.isPinned = !root.isPinned
    }

    function toggleClickThrough() {
        Plasmoid.configuration.clickThrough = !root.clickThrough
    }

    function openConfigure() {
        const action = Plasmoid.internalAction("configure")
        if (action) action.trigger()
    }

    property int desktopWidth: 320
    property int desktopHeight: 175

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

    // Fade out -> swap word -> fade in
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

    // Floating always-on-top window used when pinned
    PinnedOverlay {
        id: pinnedOverlay
        controller: root
    }

    Component.onCompleted: {
        requestNewWord("init")
    }

    fullRepresentation: Item {
        id: cardRoot
        implicitWidth: root.implicitWidth
        implicitHeight: root.implicitHeight

        onWidthChanged: if (!root.isPinned && width > 100) root.desktopWidth = Math.round(width)
        onHeightChanged: if (!root.isPinned && height > 80) root.desktopHeight = Math.round(height)

        // Hide the desktop copy while pinned so there are not two cards.
        // In Edit Mode, show a subtle placeholder so it's easy to find & configure/unpin.
        Rectangle {
            anchors.fill: parent
            radius: 28
            visible: root.isPinned && Plasmoid.containment && Plasmoid.containment.corona && Plasmoid.containment.corona.editMode
            color: Qt.rgba(0.12, 0.14, 0.18, 0.45)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.25)

            Text {
                anchors.centerIn: parent
                width: parent.width - 32
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: Qt.rgba(1, 1, 1, 0.85)
                font.pixelSize: 13
                text: i18n("JP Vocab is pinned on top.\nRight-click here or click Configure to unpin or disable Click-Through.")
            }
        }

        VocabCard {
            anchors.fill: parent
            controller: root
            isPinnedOverlay: false
            visible: !root.isPinned
        }
    }
}
