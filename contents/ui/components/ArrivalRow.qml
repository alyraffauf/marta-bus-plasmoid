import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

import "../lib/arrivals.js" as Arrivals

Item {
    id: root

    required property var arrival
    required property date currentTime
    property bool isNext: false

    implicitHeight: Kirigami.Units.gridUnit * 2.3

    readonly property bool imminent: Arrivals.isImminent(arrival.timestamp, currentTime)
    readonly property string eta: {
        const minutes = Arrivals.minutesUntil(arrival.timestamp, currentTime);
        if (minutes <= 0)
            return i18n("Due");
        return i18np("%1 min", "%1 min", minutes);
    }
    readonly property string scheduledTime: new Date(arrival.timestamp * 1000).toLocaleTimeString(Qt.locale(), Locale.ShortFormat)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.largeSpacing
        anchors.rightMargin: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.mediumSpacing

        Rectangle {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 2.6
            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.55
            radius: Kirigami.Units.smallSpacing
            color: "transparent"
            border.width: 1
            border.color: root.isNext ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor

            PlasmaComponents.Label {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.smallSpacing * 2
                text: root.arrival.routeId
                color: Kirigami.Theme.textColor
                font.weight: Font.Bold
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }
        }

        PlasmaComponents.Label {
            text: root.scheduledTime
            font.weight: root.isNext ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        PlasmaComponents.Label {
            text: root.eta
            color: root.imminent ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.textColor
            font.weight: Font.Bold
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        }
    }
}
