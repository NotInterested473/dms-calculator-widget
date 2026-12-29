import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Modules.Plugins
import qs.DCommon.Widgets

PluginSettings {
    id: root
    pluginId: "calculatorWidget"

    // swatch colors mirror makeColors() in CalculatorWidget.qml
    readonly property var themes: [
        { value: "dux", label: "Dux sync", bg: Theme.surfaceContainer, key: Theme.surfaceContainerHighest },
        { value: "deep", label: "Deep", bg: Theme.surface, key: Theme.surfaceContainerHigh },
        { value: "tinted", label: "Tinted", bg: Theme.blend(Theme.surfaceContainer, Theme.primary, 0.12), key: Theme.blend(Theme.surfaceContainerHighest, Theme.primary, 0.1) }
    ]
    // a saved theme that no longer exists counts as the default
    function savedTheme() {
        const id = root.loadValue("theme", "dux");
        return themes.some(t => t.value === id) ? id : "dux";
    }
    property string themeId: "dux"

    // -1 means "follow Dux shell"; show what that currently works out to
    function shown(key, shellValue) {
        const v = root.loadValue(key, -1);
        return v < 0 ? shellValue : v;
    }

    // which settings differ from their default (decides which reset buttons show)
    property var changed: ({})

    function updateChanged() {
        const shellBackground = Math.round(Theme.popupTransparency * 100);
        root.changed = {
            theme: savedTheme() !== "dux",
            backgroundOpacity: shown("backgroundOpacity", shellBackground) !== shellBackground,
            foregroundOpacity: shown("foregroundOpacity", 100) !== 100,
            size: shown("size", 100) !== 100
        };
    }

    onSettingChanged: updateChanged()

    function refresh() {
        backgroundRow.value = shown("backgroundOpacity", Math.round(Theme.popupTransparency * 100));
        foregroundRow.value = shown("foregroundOpacity", 100);
        sizeRow.value = shown("size", 100);
        themeId = savedTheme();
        updateChanged();
    }

    function chooseTheme(id) {
        themeId = id;
        root.saveValue("theme", id);
    }

    // put one setting back to its default
    function resetOne(key) {
        root.saveValue(key, key === "theme" ? "dux" : -1);
        refresh();
    }

    function reset() {
        ["theme", "backgroundOpacity", "foregroundOpacity", "size"].forEach(resetOne);
    }

    function copy(text) {
        Quickshell.execDetached(["dms", "cl", "copy", text]);
        ToastService.showInfo("Copied to clipboard");
    }

    // a titled section
    component Card: Rectangle {
        id: card

        property string icon: ""
        property string title: ""
        property bool changed: false
        signal resetClicked
        default property alias content: body.data

        width: parent.width
        height: layout.height + Theme.spacingL * 2
        radius: Theme.cornerRadiusL
        color: Theme.surfaceContainerHigh

        DActionButton {
            visible: card.changed
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacingM
            anchors.top: parent.top
            anchors.topMargin: Theme.spacingM
            iconName: "restart_alt"
            tooltipText: "Reset"
            onClicked: card.resetClicked()
        }

        Column {
            id: layout
            x: Theme.spacingL
            y: Theme.spacingL
            width: card.width - Theme.spacingL * 2
            spacing: Theme.spacingM

            Row {
                spacing: Theme.spacingS

                DIcon {
                    name: card.icon
                    size: Theme.iconSizeMedium
                    color: Theme.primary
                    anchors.verticalCenter: parent.verticalCenter
                }

                StyledText {
                    text: card.title
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Medium
                    color: Theme.surfaceText
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Column {
                id: body
                width: parent.width
                spacing: Theme.spacingM
            }
        }
    }

    // label, current value, reset (only when changed) and a slider
    component SliderRow: Column {
        id: row

        property string title: ""
        property bool changed: false
        signal resetClicked
        signal moved(int newValue)
        property alias value: slider.value
        property alias minimum: slider.minimum
        property alias maximum: slider.maximum

        width: parent.width
        spacing: Theme.spacingXS

        Item {
            width: parent.width
            height: Theme.buttonHeightXS

            StyledText {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: row.title
                color: Theme.surfaceText
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingXS

                DActionButton {
                    visible: row.changed
                    iconName: "restart_alt"
                    tooltipText: "Reset"
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: row.resetClicked()
                }

                Rectangle {
                    width: Theme.buttonHeightM
                    height: 26
                    radius: height / 2
                    color: Theme.surfaceContainerHighest
                    anchors.verticalCenter: parent.verticalCenter

                    StyledText {
                        anchors.centerIn: parent
                        text: slider.value + "%"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.primary
                    }
                }
            }
        }

        DSlider {
            id: slider
            width: parent.width
            showValue: false
            wheelEnabled: false
            onSliderValueChanged: v => row.moved(v)
        }
    }

    // a command with a copy button
    component CommandBox: Rectangle {
        id: box

        property string title: ""
        property string command: ""
        signal copyClicked

        width: parent.width
        height: texts.height + Theme.spacingM * 2
        radius: Theme.cornerRadiusM
        color: Theme.surfaceContainerHighest

        Column {
            id: texts
            x: Theme.spacingM
            y: Theme.spacingM
            width: box.width - copyButton.width - Theme.spacingM * 3
            spacing: Theme.spacingXS

            StyledText {
                width: parent.width
                text: box.title
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            StyledText {
                width: parent.width
                text: box.command
                isMonospace: true
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.Wrap
                color: Theme.surfaceText
            }
        }

        DActionButton {
            id: copyButton
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacingS
            anchors.verticalCenter: parent.verticalCenter
            iconName: "content_copy"
            tooltipText: "Copy"
            onClicked: box.copyClicked()
        }
    }

    onPluginServiceChanged: Qt.callLater(refresh)

    Column {
        width: parent.width
        spacing: Theme.spacingM
        Component.onCompleted: Qt.callLater(root.refresh)

        Card {
            icon: "palette"
            title: "Theme"
            changed: root.changed.theme === true
            onResetClicked: root.resetOne("theme")

            Row {
                id: tiles
                width: parent.width
                spacing: Theme.spacingS

                Repeater {
                    model: root.themes

                    Rectangle {
                        id: tile

                        required property var modelData
                        readonly property bool selected: root.themeId === modelData.value

                        width: (tiles.width - tiles.spacing * 2) / 3
                        height: 92
                        radius: Theme.cornerRadiusM
                        color: tileMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
                        border.width: selected ? 2 : 1
                        border.color: selected ? Theme.primary : Theme.outlineMedium

                        Column {
                            anchors.centerIn: parent
                            spacing: Theme.spacingS

                            // miniature keypad
                            Rectangle {
                                width: Theme.buttonHeightM
                                height: Theme.buttonHeightS
                                radius: Theme.cornerRadiusS
                                color: tile.modelData.bg
                                border.width: 1
                                border.color: Theme.outlineMedium
                                anchors.horizontalCenter: parent.horizontalCenter

                                Grid {
                                    anchors.centerIn: parent
                                    columns: 3
                                    spacing: Theme.spacingXXS

                                    Repeater {
                                        model: 6

                                        Rectangle {
                                            required property int index
                                            width: 13
                                            height: 13
                                            radius: Theme.cornerRadiusXS
                                            color: index === 5 ? Theme.primary : tile.modelData.key
                                        }
                                    }
                                }
                            }

                            StyledText {
                                text: tile.modelData.label
                                font.pixelSize: Theme.fontSizeSmall
                                color: tile.selected ? Theme.primary : Theme.surfaceText
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.chooseTheme(tile.modelData.value)
                        }
                    }
                }
            }
        }

        Card {
            icon: "tune"
            title: "Appearance"

            SliderRow {
                id: backgroundRow
                title: "Background opacity"
                changed: root.changed.backgroundOpacity === true
                onResetClicked: root.resetOne("backgroundOpacity")
                onMoved: v => root.saveValue("backgroundOpacity", v)
                minimum: 0
                maximum: 100
            }

            SliderRow {
                id: foregroundRow
                title: "Keys and text opacity"
                changed: root.changed.foregroundOpacity === true
                onResetClicked: root.resetOne("foregroundOpacity")
                onMoved: v => root.saveValue("foregroundOpacity", v)
                minimum: 30
                maximum: 100
            }

            SliderRow {
                id: sizeRow
                title: "Calculator size"
                changed: root.changed.size === true
                onResetClicked: root.resetOne("size")
                onMoved: v => root.saveValue("size", v)
                minimum: 70
                maximum: 150
            }
        }

        Card {
            icon: "keyboard"
            title: "Keyboard shortcut"

            StyledText {
                width: parent.width
                text: "Add the calculator to your bar, then bind the IPC command to a key in your compositor's config. A niri example is below."
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }

            CommandBox {
                title: "IPC command"
                command: "dms ipc call widget toggle calculatorWidget"
                onCopyClicked: root.copy(command)
            }

            CommandBox {
                title: "Example: niri keybind"
                command: 'Mod+Alt+C hotkey-overlay-title="Calculator" { spawn "dms" "ipc" "call" "widget" "toggle" "calculatorWidget"; }'
                onCopyClicked: root.copy(command)
            }
        }

        DButton {
            anchors.right: parent.right
            visible: Object.values(root.changed).some(v => v)
            text: "Reset all"
            iconName: "restart_alt"
            variant: "tonal"
            onClicked: root.reset()
        }
    }
}
