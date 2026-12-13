import QtQuick
import QtQuick.Window
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

// Floating always-on-top window pair for the pinned vocab card on Plasma 6 (Wayland/X11).
QtObject {
    id: overlay

    required property var controller

    readonly property rect screenRect: {
        const c = Plasmoid.containment
        if (c && c.screenGeometry && c.screenGeometry.width > 0) {
            return c.screenGeometry
        }
        return Qt.rect(0, 0, Screen.width > 0 ? Screen.width : 1920, Screen.height > 0 ? Screen.height : 1080)
    }

    readonly property int cardWidth: Math.max(320, overlay.controller.desktopWidth, Math.round(overlay.controller.jpFontSize * 8.5))
    readonly property int baseCardHeight: Math.max(185, overlay.controller.desktopHeight, Math.round(overlay.controller.jpFontSize * 4.8))
    readonly property int cardHeight: overlay.controller.examplesOpen ? Math.max(290, baseCardHeight) : baseCardHeight
    readonly property int defaultMarginRight: 28
    readonly property int defaultMarginTop: 52

    property bool armed: false
    property Timer armTimer: Timer {
        interval: 350
        running: overlay.controller.isPinned
        onTriggered: overlay.armed = true
    }

    property Connections pinWatch: Connections {
        target: overlay.controller
        function onIsPinnedChanged() {
            if (!overlay.controller.isPinned) {
                overlay.armed = false
            } else {
                armTimer.restart()
            }
        }
        function onExamplesOpenChanged() {
            if (overlay.controller.isPinned && overlay.armed) {
                overlay.triggerWaylandReshow()
            }
        }
    }

    // Fullscreen app detection on this screen
    property FullScreenWatch fullScreen: FullScreenWatch {
        screenRect: overlay.screenRect
    }
    readonly property bool hiddenForFullScreen: overlay.controller.hideInFullScreen && fullScreen.active

    // Drag / move state (press-and-hold 500ms then drag; double-click resets to top-right)
    property bool moving: false
    property point liveOffset: Qt.point(0, 0)
    property point startOffset: Qt.point(0, 0)
    property point pressGlobal: Qt.point(0, 0)
    property point pendingGlobal: Qt.point(0, 0)
    property bool hasPendingDrag: false

    readonly property point savedOffset: Qt.point(overlay.controller.pinnedOffsetX, overlay.controller.pinnedOffsetY)
    readonly property point activeOffset: moving ? liveOffset : savedOffset

    function baseHomeX() {
        return screenRect.x + screenRect.width - cardWidth - defaultMarginRight
    }
    function baseHomeY() {
        return screenRect.y + defaultMarginTop
    }
    function clampX(x) {
        return Math.max(screenRect.x, Math.min(screenRect.x + screenRect.width - cardWidth, x))
    }
    function clampY(y) {
        return Math.max(screenRect.y, Math.min(screenRect.y + screenRect.height - cardHeight, y))
    }

    readonly property int restX: Math.round(clampX(baseHomeX() + savedOffset.x))
    readonly property int restY: Math.round(clampY(baseHomeY() + savedOffset.y))
    readonly property int liveX: Math.round(clampX(baseHomeX() + activeOffset.x))
    readonly property int liveY: Math.round(clampY(baseHomeY() + activeOffset.y))

    property Timer dragFrameTimer: Timer {
        interval: 16
        repeat: true
        running: overlay.moving
        onTriggered: overlay.applyPendingDrag()
    }

    function lift(globalPoint) {
        hasPendingDrag = false
        startOffset = savedOffset
        liveOffset = savedOffset
        pressGlobal = globalPoint
        moving = true
    }

    function dragTo(globalPoint) {
        pendingGlobal = globalPoint
        hasPendingDrag = true
    }

    function applyPendingDrag() {
        if (!hasPendingDrag) return
        hasPendingDrag = false
        const x = clampX(baseHomeX() + startOffset.x + pendingGlobal.x - pressGlobal.x)
        const y = clampY(baseHomeY() + startOffset.y + pendingGlobal.y - pressGlobal.y)
        liveOffset = Qt.point(Math.round(x - baseHomeX()), Math.round(y - baseHomeY()))
    }

    function drop() {
        applyPendingDrag()
        Plasmoid.configuration.pinnedOffsetX = liveOffset.x
        Plasmoid.configuration.pinnedOffsetY = liveOffset.y
        moving = false
        triggerWaylandReshow()
    }

    function resetPosition() {
        Plasmoid.configuration.pinnedOffsetX = 0
        Plasmoid.configuration.pinnedOffsetY = 0
        triggerWaylandReshow()
    }

    // Wayland workaround: a shown Notification dialog ignores x/y/size updates until hidden and re-shown.
    property bool reshowing: false
    property Timer reshowTimer: Timer {
        interval: 50
        onTriggered: overlay.reshowing = false
    }
    function triggerWaylandReshow() {
        reshowing = true
        reshowTimer.restart()
    }

    property VocabCard pinnedCardRef: null

    property PlasmaCore.Dialog drawWindow: PlasmaCore.Dialog {
        type: PlasmaCore.Dialog.Notification
        location: PlasmaCore.Types.Floating
        backgroundHints: PlasmaCore.Dialog.NoBackground
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
               | Qt.WindowTransparentForInput
        hideOnWindowDeactivate: false
        x: overlay.liveX
        y: overlay.liveY
        visible: overlay.controller.isPinned && overlay.armed && !overlay.hiddenForFullScreen && !overlay.reshowing

        mainItem: VocabCard {
            id: pinnedCard
            width: overlay.cardWidth
            height: overlay.cardHeight
            controller: overlay.controller
            isPinnedOverlay: true
            interactiveButtons: !overlay.controller.clickThrough
            dragging: overlay.moving
            Component.onCompleted: overlay.pinnedCardRef = pinnedCard
        }
    }

    property PlasmaCore.Dialog clickWindow: PlasmaCore.Dialog {
        type: PlasmaCore.Dialog.Notification
        location: PlasmaCore.Types.Floating
        backgroundHints: PlasmaCore.Dialog.NoBackground
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
        hideOnWindowDeactivate: false
        x: overlay.restX
        y: overlay.restY
        visible: overlay.controller.isPinned && overlay.armed && !overlay.controller.clickThrough
                 && !overlay.hiddenForFullScreen && !overlay.reshowing

        mainItem: MouseArea {
            id: overlayMouse
            width: overlay.cardWidth
            height: overlay.cardHeight
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: overlay.moving ? Qt.ClosedHandCursor : (overButton(mouseX, mouseY) ? Qt.PointingHandCursor : Qt.ArrowCursor)

            property point pressPt: Qt.point(0, 0)
            property bool dragged: false
            readonly property int holdSlop: 5

            function inPause(x, y) {
                return !overlay.controller.examplesOpen && x >= 6 && x <= 42 && y >= 6 && y <= 40
            }
            function inPin(x, y) {
                return x >= (width - 42) && x <= (width - 6) && y >= 6 && y <= 40
            }
            function inPrev(x, y) {
                return !overlay.controller.examplesOpen && x >= 6 && x <= 46 && y >= (height / 2 - 22) && y <= (height / 2 + 22)
            }
            function inNext(x, y) {
                return !overlay.controller.examplesOpen && x >= (width - 46) && x <= (width - 6) && y >= (height / 2 - 22) && y <= (height / 2 + 22)
            }
            function overButton(x, y) {
                return inPause(x, y) || inPin(x, y) || inPrev(x, y) || inNext(x, y)
                       || overlay.controller.quizMode
                       || (!overlay.controller.examplesOpen && overlay.controller.currentWord.examples && overlay.controller.currentWord.examples.length > 0)
            }

            onContainsMouseChanged: {
                overlay.controller.hoverPaused = containsMouse
            }

            Timer {
                id: holdTimer
                interval: 220
                onTriggered: {
                    overlayMouse.dragged = true
                    overlay.lift(overlayMouse.mapToGlobal(overlayMouse.pressPt.x, overlayMouse.pressPt.y))
                }
            }

            onPressed: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    contextMenu.open(mouse.x, mouse.y)
                    return
                }
                pressPt = Qt.point(mouse.x, mouse.y)
                dragged = false
                if (!inPause(mouse.x, mouse.y) && !inPin(mouse.x, mouse.y) && !inPrev(mouse.x, mouse.y) && !inNext(mouse.x, mouse.y)) {
                    holdTimer.restart()
                }
            }

            onPositionChanged: function(mouse) {
                if (overlay.moving) {
                    overlay.dragTo(mapToGlobal(mouse.x, mouse.y))
                    return
                }
                if (holdTimer.running && Math.hypot(mouse.x - pressPt.x, mouse.y - pressPt.y) > holdSlop) {
                    holdTimer.stop()
                }
            }

            onReleased: {
                holdTimer.stop()
                if (overlay.moving) {
                    overlay.drop()
                }
            }

            onClicked: function(mouse) {
                if (dragged) return
                if (inPause(mouse.x, mouse.y)) {
                    overlay.controller.togglePause()
                } else if (inPin(mouse.x, mouse.y)) {
                    if (overlay.controller.examplesOpen) {
                        overlay.controller.examplesOpen = false
                    } else {
                        overlay.controller.togglePin()
                    }
                } else if (inPrev(mouse.x, mouse.y)) {
                    overlay.controller.goPrev()
                } else if (inNext(mouse.x, mouse.y)) {
                    overlay.controller.goNext()
                } else if (!overlay.controller.examplesOpen) {
                    if (overlay.controller.quizMode && !overlay.controller.meaningRevealed) {
                        overlay.controller.meaningRevealed = true
                    } else if (overlay.controller.currentWord.examples && overlay.controller.currentWord.examples.length > 0) {
                        overlay.controller.examplesOpen = true
                    }
                }
            }

            onDoubleClicked: function(mouse) {
                holdTimer.stop()
                if (!inPause(mouse.x, mouse.y) && !inPin(mouse.x, mouse.y) && !inPrev(mouse.x, mouse.y) && !inNext(mouse.x, mouse.y)) {
                    overlay.resetPosition()
                }
            }

            onWheel: function(wheel) {
                if (overlay.controller.examplesOpen && overlay.pinnedCardRef) {
                    overlay.pinnedCardRef.scrollExamples(wheel.angleDelta.y)
                }
            }

            PlasmaExtras.Menu {
                id: contextMenu
                visualParent: overlayMouse

                PlasmaExtras.MenuItem {
                    text: i18n("Next Word")
                    icon: "go-next"
                    onClicked: overlay.controller.goNext()
                }
                PlasmaExtras.MenuItem {
                    text: i18n("Previous Word")
                    icon: "go-previous"
                    onClicked: overlay.controller.goPrev()
                }
                PlasmaExtras.MenuItem {
                    text: overlay.controller.userPaused ? i18n("Resume Timer") : i18n("Pause Timer")
                    icon: overlay.controller.userPaused ? "media-playback-start" : "media-playback-pause"
                    checkable: true
                    checked: overlay.controller.userPaused
                    onClicked: overlay.controller.togglePause()
                }
                PlasmaExtras.MenuItem {
                    visible: overlay.controller.currentWord.examples && overlay.controller.currentWord.examples.length > 0
                    text: overlay.controller.examplesOpen ? i18n("Close Examples") : i18n("Show Examples")
                    icon: "view-list-text"
                    onClicked: overlay.controller.examplesOpen = !overlay.controller.examplesOpen
                }
                PlasmaExtras.MenuItem { separator: true }
                PlasmaExtras.MenuItem {
                    text: i18n("Copy Japanese Word")
                    icon: "edit-copy"
                    onClicked: overlay.controller.copyCurrentWord()
                }
                PlasmaExtras.MenuItem {
                    text: i18n("Look up on Jisho.org")
                    icon: "internet-web-browser"
                    onClicked: overlay.controller.openJisho()
                }
                PlasmaExtras.MenuItem { separator: true }
                PlasmaExtras.MenuItem {
                    text: i18n("Quiz Mode")
                    checkable: true
                    checked: overlay.controller.quizMode
                    onClicked: Plasmoid.configuration.quizMode = !overlay.controller.quizMode
                }
                PlasmaExtras.MenuItem {
                    text: i18n("Click-Through")
                    checkable: true
                    checked: overlay.controller.clickThrough
                    onClicked: overlay.controller.toggleClickThrough()
                }
                PlasmaExtras.MenuItem {
                    text: i18n("Unpin")
                    icon: "window-unpin"
                    onClicked: overlay.controller.togglePin()
                }
                PlasmaExtras.MenuItem { separator: true }
                PlasmaExtras.MenuItem {
                    text: i18n("Configure…")
                    icon: "configure"
                    onClicked: overlay.controller.openConfigure()
                }
            }
        }
    }
}
