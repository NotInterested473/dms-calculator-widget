import QtQuick
import qs.Common
import qs.DCommon.Widgets

Rectangle {
    id: key

    property string label: ""
    property string icon: ""
    property color baseColor: Theme.surfaceContainerHigh
    property color textColor: Theme.surfaceText
    property int textSize: Theme.fontSizeLarge

    signal activated

    radius: Theme.cornerRadiusS
    color: baseColor
    opacity: enabled ? 1 : 0.38

    // hover / press state layer
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: key.textColor
        opacity: mouse.pressed ? 0.16 : (mouse.containsMouse ? 0.08 : 0)
    }

    StyledText {
        anchors.centerIn: parent
        visible: key.icon === ""
        text: key.label
        color: key.textColor
        font.pixelSize: key.textSize
        wrapMode: Text.NoWrap
    }

    DIcon {
        anchors.centerIn: parent
        visible: key.icon !== ""
        name: key.icon
        size: Theme.iconSizeMedium
        color: key.textColor
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: key.activated()
    }
}
