import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Column {
    id: root

    required property string stopName
    required property string officialStopName
    required property var arrivals
    required property date currentTime

    width: parent ? parent.width : implicitWidth
    spacing: 0

    Column {
        width: parent.width
        height: root.officialStopName.length > 0 ? Kirigami.Units.gridUnit * 3 : Kirigami.Units.gridUnit * 1.8
        spacing: 0

        RowLayout {
            width: parent.width
            height: Kirigami.Units.gridUnit * 1.8

            PlasmaComponents.Label {
                text: root.stopName
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.fillWidth: true
            }
        }

        PlasmaComponents.Label {
            width: parent.width - Kirigami.Units.largeSpacing * 2
            x: Kirigami.Units.largeSpacing
            height: Kirigami.Units.gridUnit * 1.2
            visible: root.officialStopName.length > 0
            text: root.officialStopName
            color: Kirigami.Theme.disabledTextColor
            font: Kirigami.Theme.smallFont
            elide: Text.ElideRight
        }
    }

    Kirigami.Separator {
        width: parent.width - Kirigami.Units.largeSpacing * 2
        anchors.horizontalCenter: parent.horizontalCenter
    }

    Repeater {
        model: root.arrivals

        delegate: ArrivalRow {
            required property int index
            required property var modelData

            width: root.width
            arrival: modelData
            currentTime: root.currentTime
            isNext: index === 0
        }
    }
}
