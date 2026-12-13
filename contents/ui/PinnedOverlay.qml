import QtQuick
import QtQuick.Window
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

// Floating always-on-top window pair for the pinned vocab card on Plasma 6 (Wayland/X11).
// Uses two PlasmaCore.Dialog.Notification windows (like org.eslam.dynamicisland):
// - drawWindow: transparent for input, renders the frosted card.
// - clickWindow: captures clicks (Prev/Next/Pin/Quiz) and press-and-hold drag; hidden when clickThrough is enabled.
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
    readonly property int cardHeight: Math.max(175, overlay.controller.desktopHeight, Math.round(overlay.controller.jpFontSize * 4.5))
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

    // Wayland workaround: a shown Notification dialog ignores x/y updates until hidden and re-shown.
    property bool reshowing: false
    property Timer reshowTimer: Timer {
        interval: 50
        onTriggered: overlay.reshowing = false
    }
    function triggerWaylandReshow() {
        reshowing = true
        reshowTimer.restart()
    }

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
            width: overlay.cardWidth
            height: overlay.cardHeight
            controller: overlay.controller
            isPinnedOverlay: true
            interactiveButtons: !overlay.controller.clickThrough
            dragging: overlay.moving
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

            function inPrev(x, y) {
                return x >= 6 && x <= 46 && y >= (height / 2 - 22) && y <= (height / 2 + 22)
            }
            function inNext(x, y) {
                return x >= (width - 46) && x <= (width - 6) && y >= (height / 2 - 22) && y <= (height / 2 + 22)
            }
            function inPin(x, y) {
                return x >= (width - 42) && x <= (width - 6) && y >= 6 && y <= 40
            }
            function overButton(x, y) {
                return inPin(x, y) || inPrev(x, y) || inNext(x, y) || overlay.controller.quizMode
            }

            Timer {
                id: holdTimer
                interval: 500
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
                if (!inPin(mouse.x, mouse.y) && !inPrev(mouse.x, mouse.y) && !inNext(mouse.x, mouse.y)) {
                    holdTimer.restart()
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
                if (inPin(mouse.x, mouse.y)) {
                    overlay.controller.togglePin()
                } else if (inPrev(mouse.x, mouse.y)) {
                    overlay.controller.goPrev()
                } else if (inNext(mouse.x, mouse.y)) {
                    overlay.controller.goNext()
                } else if (overlay.controller.quizMode) {
                    overlay.controller.meaningRevealed = !overlay.controller.meaningRevealed
                }
            }

            onDoubleClicked: function(mouse) {
                holdTimer.stop()
                if (!inPin(mouse.x, mouse.y) && !inPrev(mouse.x, mouse.y) && !inNext(mouse.x, mouse.y)) {
                    overlay.resetPosition()
                }
            }
        }
    }
}
