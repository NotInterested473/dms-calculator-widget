import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "Calc.js" as Calc

Column {
    id: body

    required property var host      // the plugin widget (state and actions)
    required property var colors    // palette from the chosen theme
    property string panel: ""       // "", "history" or "memory"
    signal closeRequested

    spacing: Theme.spacingXS
    focus: true

    Keys.onPressed: event => {
        let k = "";
        if (event.key === Qt.Key_Escape) {
            body.closeRequested();
            event.accepted = true;
            return;
        }
        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_C) {
            body.host.copyValue();
            event.accepted = true;
            return;
        }
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
        return;
        if (/^[0-9+\-*\/%=.]$/.test(event.text))
        k = event.text;
        else if (event.text === ",")
        k = ".";
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
        k = "=";
        else if (event.key === Qt.Key_Backspace)
        k = "BS";
        else if (event.key === Qt.Key_Delete)
        k = "CE";
        else if (event.text === "c" || event.text === "C")
        k = "C";
        else if (event.key === Qt.Key_F9)
        k = "neg";
        if (k !== "") {
            body.host.press(k);
            event.accepted = true;
        }
    }

    // header
    Item {
        width: parent.width
        height: 40

        StyledText {
            anchors.left: parent.left
            anchors.leftMargin: Theme.spacingS
            anchors.verticalCenter: parent.verticalCenter
            text: "Standard"
            font.pixelSize: Theme.fontSizeXLarge
            color: body.colors.text
        }

        CalcKey {
            id: historyKey
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: 36
            icon: "history"
            textColor: body.colors.text
            baseColor: body.panel === "history" ? body.colors.accent : "transparent"
            onActivated: body.panel = body.panel === "history" ? "" : "history"
        }

        CalcKey {
            anchors.right: historyKey.left
            anchors.rightMargin: Theme.spacingXS
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: 36
            icon: "push_pin"
            textColor: body.colors.text
            baseColor: body.host.pinned ? body.colors.accent : "transparent"
            onActivated: {
                body.host.pinned = !body.host.pinned;
                body.forceActiveFocus();
            }
        }
    }

    // display
    Item {
        width: parent.width
        height: 92

        StyledText {
            anchors.top: parent.top
            width: parent.width
            height: 24
            horizontalAlignment: Text.AlignRight
            text: body.host.calc.expr
            color: body.colors.subText
            font.pixelSize: Theme.fontSizeMedium
            wrapMode: Text.NoWrap
            elide: Text.ElideLeft
        }

        StyledText {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 64
            horizontalAlignment: Text.AlignRight
            text: Calc.display(body.host.calc)
            color: body.host.calc.error ? body.colors.error : body.colors.text
            font.pixelSize: body.host.calc.error ? Theme.fontSizeXLarge : Theme.fontSizeDisplay
            font.weight: Font.DemiBold
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Theme.fontSizeMedium
            wrapMode: Text.NoWrap
        }
    }

    // memory row
    Row {
        width: parent.width

        Repeater {
            model: ["MC", "MR", "M+", "M-", "MS", "M▾"]

            CalcKey {
                required property string modelData
                width: body.width / 6
                height: 30
                label: modelData === "M-" ? "M−" : modelData
                textSize: Theme.fontSizeSmall
                baseColor: "transparent"
                textColor: body.colors.text
                enabled: {
                    const needsMemory = modelData === "MC" || modelData === "MR" || modelData === "M▾";
                    if (needsMemory && body.host.calc.memory.length === 0)
                    return false;
                    return !body.host.calc.error || modelData === "MC" || modelData === "MR";
                }
                onActivated: {
                    if (modelData === "M▾")
                    body.panel = body.panel === "memory" ? "" : "memory";
                    else
                    body.host.press(modelData);
                }
            }
        }
    }

    Item {
        width: parent.width
        height: keypad.height

        Grid {
            id: keypad
            columns: 4
            spacing: Theme.spacingXXS
            visible: body.panel === ""

            Repeater {
                model: [
                    { k: "%", t: "%" }, { k: "CE", t: "CE" }, { k: "C", t: "C" }, { k: "BS", t: "", i: "backspace" },
                    { k: "inv", t: "¹⁄ₓ" }, { k: "sqr", t: "x²" }, { k: "sqrt", t: "²√x" }, { k: "/", t: "÷" },
                    { k: "7", t: "7" }, { k: "8", t: "8" }, { k: "9", t: "9" }, { k: "*", t: "×" },
                    { k: "4", t: "4" }, { k: "5", t: "5" }, { k: "6", t: "6" }, { k: "-", t: "−" },
                    { k: "1", t: "1" }, { k: "2", t: "2" }, { k: "3", t: "3" }, { k: "+", t: "+" },
                    { k: "neg", t: "⁺⁄₋" }, { k: "0", t: "0" }, { k: ".", t: "." }, { k: "=", t: "=" }
                ]

                CalcKey {
                    required property var modelData
                    readonly property bool isNumber: /^([0-9]|\.|neg)$/.test(modelData.k)
                    // top two rows, operator column and +/-: a softer shade of the accent than "="
                    readonly property bool isAccent: /^(%|CE|C|BS|inv|sqr|sqrt|\/|\*|-|\+|neg)$/.test(modelData.k)
                    readonly property bool isEquals: modelData.k === "="

                    width: (body.width - keypad.spacing * 3) / 4
                    height: 46
                    label: modelData.t
                    icon: modelData.i || ""
                    textSize: isNumber || isEquals ? Theme.fontSizeXLarge : Theme.fontSizeLarge
                    baseColor: isEquals ? body.colors.equals : (isAccent ? body.colors.accent : (isNumber ? body.colors.number : body.colors.fn))
                    textColor: isEquals ? body.colors.equalsText : body.colors.text
                    enabled: !body.host.calc.error || /^([0-9]|\.|C|CE|BS|=)$/.test(modelData.k)
                    onActivated: {
                        body.host.press(modelData.k);
                        body.forceActiveFocus();
                    }
                }
            }
        }

        // history / memory list, drawn in place of the keypad
        Item {
            anchors.fill: parent
            visible: body.panel !== ""

            readonly property var entries: body.panel === "memory" ? body.host.calc.memory.map(v => ({ expr: "", value: v })) : body.host.calc.history

            StyledText {
                anchors.centerIn: parent
                visible: parent.entries.length === 0
                text: body.panel === "memory" ? "Nothing saved in memory" : "There's no history yet"
                color: body.colors.subText
            }

            DListView {
                anchors.fill: parent
                clip: true
                spacing: Theme.spacingXS
                model: parent.entries

                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: entry.height + Theme.spacingS * 2
                    radius: Theme.cornerRadiusS
                    color: hover.containsMouse ? body.colors.number : body.colors.fn

                    Column {
                        id: entry
                        x: Theme.spacingM
                        y: Theme.spacingS
                        width: parent.width - Theme.spacingM * 2

                        StyledText {
                            width: parent.width
                            visible: text !== ""
                            horizontalAlignment: Text.AlignRight
                            text: modelData.expr
                            color: body.colors.subText
                            font.pixelSize: Theme.fontSizeSmall
                        }

                        StyledText {
                            width: parent.width
                            horizontalAlignment: Text.AlignRight
                            text: Calc.format(modelData.value)
                            color: body.colors.text
                            font.pixelSize: Theme.fontSizeXLarge
                        }
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            body.host.commit(Calc.recall(body.host.calc, modelData.value));
                            body.panel = "";
                            body.forceActiveFocus();
                        }
                    }
                }
            }
        }
    }
}
