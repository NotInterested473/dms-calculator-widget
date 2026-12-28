import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import qs.Modules.Plugins
import "Calc.js" as Calc

PluginComponent {
    id: root

    // settings; -1 (or unset) means "follow Dux shell"
    function setting(key) {
        const v = pluginData[key];
        return v === undefined ? -1 : v;
    }
    readonly property real backgroundAlpha: setting("backgroundOpacity") < 0 ? Theme.popupTransparency : setting("backgroundOpacity") / 100
    readonly property real foregroundAlpha: setting("foregroundOpacity") < 0 ? 1 : setting("foregroundOpacity") / 100
    readonly property real sizeFactor: setting("size") < 0 ? 1 : setting("size") / 100
    readonly property var colors: makeColors(pluginData.theme || "dux")

    function gray(n) {
        return Qt.rgba(n / 255, n / 255, n / 255, 1);
    }

    function makeColors(name) {
        const fixed = {
            dark: { bg: 32, number: 59, fn: 50, text: 255, sub: 160 },
            light: { bg: 243, number: 255, fn: 230, text: 26, sub: 92 },
            black: { bg: 0, number: 26, fn: 16, text: 255, sub: 150 }
        }[name];
        const base = fixed ? {
            bg: gray(fixed.bg), number: gray(fixed.number), fn: gray(fixed.fn),
            text: gray(fixed.text), subText: gray(fixed.sub),
            error: name === "light" ? Qt.rgba(0.70, 0.15, 0.12, 1) : Qt.rgba(1, 0.54, 0.5, 1)
        } : {
            bg: Theme.surfaceContainer, number: Theme.surfaceContainerHighest, fn: Theme.surfaceContainerHigh,
            text: Theme.surfaceText, subText: Theme.surfaceVariantText, error: Theme.error
        };
        // the accent always follows the shell
        base.accent = Theme.blend(base.fn, Theme.primary, 0.4);
        base.equals = Theme.primary;
        base.equalsText = Theme.primaryText;
        return base;
    }

    // where to open, filled in when the pill is clicked
    property bool panelOpen: false
    property var panelScreen: null
    property real anchorX: 0
    property real anchorY: 0
    property real anchorWidth: 0

    pillClickAction: (x, y, width, section, screen) => {
        root.anchorX = x;
        root.anchorY = y;
        root.anchorWidth = width;
        root.panelScreen = screen;
        root.panelOpen = !root.panelOpen;
    }

    // shared through a plugin global so every monitor's pill shows the same thing
    property var calc: Calc.initial()

    readonly property string pillValue: calc.error || calc.answer
    readonly property color pillColor: calc.error ? Theme.error : Theme.widgetTextColor

    function syncState() {
        if (pluginService && pluginId)
            calc = pluginService.getGlobalVar(pluginId, "calc", calc);
    }

    function commit(next) {
        calc = next;
        if (pluginService && pluginId)
            pluginService.setGlobalVar(pluginId, "calc", next);
    }

    function press(key) {
        commit(Calc.press(calc, key));
    }

    function copyValue() {
        if (calc.error)
            return;
        const text = Calc.display(calc).replace(/,/g, "");
        Quickshell.execDetached(["dms", "cl", "copy", text]);
        ToastService.showInfo("Copied " + text);
    }

    onPluginServiceChanged: syncState()
    onPluginIdChanged: syncState()

    Connections {
        target: root.pluginService
        function onGlobalVarChanged(changedId, varName) {
            if (changedId === root.pluginId && varName === "calc")
                root.syncState();
        }
    }

    pillRightClickAction: () => root.copyValue()
    pillMiddleClickAction: () => root.press("C")

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            DIcon {
                name: root.calc.error ? "error" : "calculate"
                size: root.iconSize
                color: root.calc.error ? Theme.error : Theme.widgetIconColor
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                visible: root.pillValue !== ""
                text: root.pillValue
                color: root.pillColor
                font.pixelSize: root.textSize
                font.weight: Font.Medium
                wrapMode: Text.NoWrap
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXXS

            DIcon {
                name: root.calc.error ? "error" : "calculate"
                size: root.iconSize
                color: root.calc.error ? Theme.error : Theme.widgetIconColor
                anchors.horizontalCenter: parent.horizontalCenter
            }

            // a vertical bar is narrow: long answers are cut, errors read "Err"
            StyledText {
                visible: root.pillValue !== ""
                text: root.calc.error ? "Err" : (root.pillValue.length > 5 ? root.pillValue.slice(0, 4) + "…" : root.pillValue)
                color: root.pillColor
                font.pixelSize: root.textSize
                wrapMode: Text.NoWrap
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    // Tells Dux shell this panel is an open popout, so region screenshot can snap
    // to it and opening another popout closes it.
    QtObject {
        id: surfaceHandle

        readonly property string layerNamespace: "dms:calculator"
        readonly property var screen: root.panelScreen
        readonly property bool shouldBeVisible: root.panelOpen
        readonly property bool isClosing: false
        readonly property real renderedAlignedX: panel.x
        readonly property real renderedAlignedY: panel.y
        readonly property real renderedAlignedWidth: panel.width
        readonly property real renderedAlignedHeight: panel.height

        function close() {
            root.panelOpen = false;
        }
    }

    onPanelOpenChanged: panelOpen ? PopoutManager.showPopout(surfaceHandle) : PopoutManager.hidePopout(surfaceHandle)
    Component.onDestruction: if (panelOpen)
        PopoutManager.hidePopout(surfaceHandle)

    // own window rather than the shell popout, so opacity and size can be changed
    PanelWindow {
        id: win
        screen: root.panelScreen
        visible: root.panelOpen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        // let the screenshot selector have the keyboard while it is up
        WlrLayershell.keyboardFocus: root.panelOpen && !PopoutManager.screenshotActive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "dms-plugin:calculator"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        onVisibleChanged: if (visible)
            Qt.callLater(() => view.forceActiveFocus())

        // click outside to close
        MouseArea {
            anchors.fill: parent
            onClicked: root.panelOpen = false
        }

        Rectangle {
            id: panel

            readonly property int edge: root.barConfig?.position ?? 0   // 0 top, 1 bottom, 2 left, 3 right
            readonly property real baseWidth: 340
            readonly property real baseHeight: view.implicitHeight + Theme.spacingM * 2
            readonly property real factor: Math.max(0.5, Math.min(root.sizeFactor, (win.width - 16) / baseWidth, (win.height - 80) / Math.max(1, baseHeight)))

            function clamp(v, max) {
                return Math.max(8, Math.min(v, max - 8));
            }

            width: baseWidth * factor
            height: baseHeight * factor
            x: clamp(edge === 2 ? root.anchorX : (edge === 3 ? root.anchorX - width : root.anchorX + root.anchorWidth / 2 - width / 2), win.width - width)
            y: clamp(edge === 0 ? root.anchorY : (edge === 1 ? root.anchorY - height : root.anchorY - height / 2), win.height - height)
            radius: Theme.cornerRadiusL
            color: Theme.withAlpha(root.colors.bg, root.backgroundAlpha)
            border.width: 1
            border.color: Theme.outlineMedium

            // swallow clicks between the keys
            MouseArea {
                anchors.fill: parent
            }

            CalculatorView {
                id: view
                x: Theme.spacingM * panel.factor
                y: Theme.spacingM * panel.factor
                width: panel.baseWidth - Theme.spacingM * 2
                scale: panel.factor
                transformOrigin: Item.TopLeft
                opacity: root.foregroundAlpha
                host: root
                colors: root.colors
                onCloseRequested: root.panelOpen = false
            }
        }
    }
}
