import QtQuick

import org.kde.kirigami as Kirigami

Item {
    id: root

    implicitWidth: Kirigami.Units.iconSizes.small * 1.7
    implicitHeight: Kirigami.Units.iconSizes.small
    clip: true

    Row {
        anchors.centerIn: parent
        spacing: root.height * 0.12

        Rectangle {
            width: root.height * 0.24
            height: root.height * 1.2
            rotation: -25
            color: "#0072ce"
        }

        Rectangle {
            width: root.height * 0.24
            height: root.height * 1.2
            rotation: -25
            color: "#f5b335"
        }

        Rectangle {
            width: root.height * 0.24
            height: root.height * 1.2
            rotation: -25
            color: "#e75b24"
        }
    }
}
