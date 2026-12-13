import QtQuick
import QtQuick.Effects
import org.kde.plasma.plasmoid

// Frosted-glass backdrop for Plasma 6 desktop widgets.
// Captures the wallpaper region behind the widget via ShaderEffectSource and
// blurs it with Qt6's built-in MultiEffect, clipped to rounded corners.
// Falls back to a translucent gradient when no wallpaper item is available
// (e.g., in plasmoidviewer or inside a panel).
Item {
    id: glass

    property real radius: 28
    property real cardOpacity: 0.78
    property real blurAmount: 0.92
    property int blurMax: 48
    property bool liveBlur: false
    property bool disableWallpaperBlur: false

    readonly property var wallpaperItem: {
        if (disableWallpaperBlur) return null
        const c = Plasmoid.containment
        if (!c) return null
        const w = c.wallpaperGraphicsObject
        if (!w) return null
        return findRenderableSource(w)
    }

    readonly property bool active: wallpaperItem !== null
                                   && wallpaperItem.width > 0
                                   && wallpaperItem.height > 0
                                   && width > 0
                                   && height > 0

    readonly property bool inEditMode: Plasmoid.containment && Plasmoid.containment.corona
                                       ? Plasmoid.containment.corona.editMode === true
                                       : false

    property real _offX: 0
    property real _offY: 0

    function isLoader(n) {
        return n && n.sourceComponent !== undefined && n.item !== undefined
    }

    function findRenderableSource(node) {
        if (!node) return null
        if (isLoader(node)) return findRenderableSource(node.item)
        if (node.width > 0 && node.height > 0) return node
        if (node.children && node.children.length > 0) {
            for (let i = 0; i < node.children.length; i++) {
                const inner = findRenderableSource(node.children[i])
                if (inner) return inner
            }
        }
        return null
    }

    function updateGeometry() {
        if (!wallpaperItem || width <= 0 || height <= 0) return
        const p = glass.mapToItem(wallpaperItem, 0, 0)
        const nx = Math.round(p.x)
        const ny = Math.round(p.y)
        if (nx !== _offX || ny !== _offY) {
            _offX = nx
            _offY = ny
            if (!liveBlur) backdropSource.scheduleUpdate()
        }
    }

    // Poll position only while Edit Mode is active so dragging keeps the blur aligned
    // with zero timer overhead during normal desktop use.
    Timer {
        interval: 50
        repeat: true
        running: glass.active && glass.visible && glass.inEditMode
        onTriggered: glass.updateGeometry()
    }

    onInEditModeChanged: {
        updateGeometry()
        if (!liveBlur && active) backdropSource.scheduleUpdate()
    }

    onWidthChanged: {
        updateGeometry()
        if (!liveBlur && active) backdropSource.scheduleUpdate()
    }
    onHeightChanged: {
        updateGeometry()
        if (!liveBlur && active) backdropSource.scheduleUpdate()
    }
    onVisibleChanged: {
        if (visible) {
            updateGeometry()
            if (!liveBlur && active) backdropSource.scheduleUpdate()
        }
    }
    Component.onCompleted: Qt.callLater(updateGeometry)

    // 1. Capture only the wallpaper rectangle directly behind this widget.
    ShaderEffectSource {
        id: backdropSource
        anchors.fill: parent
        visible: false
        live: glass.liveBlur
        sourceItem: glass.active ? glass.wallpaperItem : null
        sourceRect: glass.active
            ? Qt.rect(
                Math.max(0, Math.min(glass._offX, glass.wallpaperItem.width - glass.width)),
                Math.max(0, Math.min(glass._offY, glass.wallpaperItem.height - glass.height)),
                Math.max(1, Math.min(glass.width, glass.wallpaperItem.width)),
                Math.max(1, Math.min(glass.height, glass.wallpaperItem.height))
            )
            : Qt.rect(0, 0, 1, 1)
        hideSource: false
        smooth: true
        onSourceItemChanged: if (sourceItem) scheduleUpdate()
    }

    // 2. Rounded-rect alpha mask for MultiEffect so the blur has clean 28px corners.
    Item {
        id: maskItem
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        Rectangle {
            anchors.fill: parent
            radius: glass.radius
            color: "#ffffff"
            antialiasing: true
        }
    }

    // 3. Real wallpaper blur (cached in a GPU texture when liveBlur is false).
    MultiEffect {
        id: blurEffect
        anchors.fill: parent
        visible: glass.active
        source: backdropSource
        autoPaddingEnabled: false
        blurEnabled: true
        blur: glass.blurAmount
        blurMax: glass.blurMax
        maskEnabled: true
        maskSource: maskItem
        maskThresholdMin: 0.0
        maskSpreadAtMin: 1.0
        layer.enabled: !glass.liveBlur
        layer.smooth: true
    }

    // 4. Fallback translucent base when wallpaper capture isn't available (e.g. plasmoidviewer / panel).
    Rectangle {
        anchors.fill: parent
        radius: glass.radius
        visible: !glass.active
        color: Qt.rgba(0.10, 0.12, 0.16, Math.min(0.88, glass.cardOpacity))
        antialiasing: true
    }

    // 5. Frosted-glass tint + soft white gradient + thin light border.
    Rectangle {
        anchors.fill: parent
        radius: glass.radius
        antialiasing: true
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Qt.rgba(1.0, 1.0, 1.0, 0.22 * glass.cardOpacity)
            }
            GradientStop {
                position: 0.45
                color: Qt.rgba(0.95, 0.97, 1.0, 0.10 * glass.cardOpacity)
            }
            GradientStop {
                position: 1.0
                color: Qt.rgba(0.12, 0.14, 0.20, 0.28 * glass.cardOpacity)
            }
        }
        border.width: 1
        border.color: Qt.rgba(1.0, 1.0, 1.0, 0.32)
    }

    // Subtle inner top specular rim for crisp glass depth.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, glass.radius - 1)
        antialiasing: true
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1.0, 1.0, 1.0, 0.12)
    }
}
